import 'dart:io';

import 'package:bilimusic/feature/updater/data/update_repository.dart';

Future<void> installLinuxSystemPackage(
  String format,
  File file, {
  required String sha256Hex,
  Future<Process> Function(String, List<String>) start = Process.start,
}) async {
  final String suffix = switch (format) {
    'deb' => 'deb',
    'rpm' => 'rpm',
    'arch' => 'pkg.tar.zst',
    _ => throw const UpdateDownloadException('不支持的 Linux 安装包格式'),
  };
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(sha256Hex)) {
    throw const UpdateDownloadException('安装包缺少有效的 SHA-256 校验值');
  }
  try {
    final Process process = await start('/usr/bin/pkexec', <String>[
      '--disable-internal-agent',
      '/bin/sh',
      '-ec',
      _installScript,
      'bili-music-update',
      suffix,
      sha256Hex.toLowerCase(),
    ]);
    try {
      await Future.wait<void>([
        process.stdout.drain<void>(),
        process.stderr.drain<void>(),
        process.stdin
            .addStream(file.openRead())
            .whenComplete(process.stdin.close),
      ]);
    } on IOException {
      if (await process.exitCode == 0) rethrow;
    }
    final int code = await process.exitCode;
    if (code != 0) {
      throw UpdateDownloadException(switch (code) {
        126 => '已取消安装授权',
        127 => '无法获取安装授权，请检查系统授权代理和包管理器',
        65 => '安装包校验失败，请重新下载',
        69 => '未找到 dnf 或 zypper，无法安装 RPM 包',
        _ => '系统安装失败，请检查软件包依赖和版本（退出码 $code）',
      });
    }
  } on ProcessException {
    throw const UpdateDownloadException('无法启动系统授权，请检查是否已安装 pkexec');
  } on IOException {
    throw const UpdateDownloadException('无法传输安装包，请重新下载');
  }
}

const String _installScript = r'''
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
dir=$(mktemp -d /var/tmp/bili-music.XXXXXXXXXX)
trap 'rm -rf -- "$dir"' EXIT
pkg="$dir/bili-music.$1"
cat > "$pkg"
printf '%s  %s\n' "$2" "$pkg" | sha256sum -c - || exit 65
case "$1" in
  deb)
    [ "$(dpkg-deb -f "$pkg" Package)" = bili-music ] || exit 65
    version=$(dpkg-deb -f "$pkg" Version)
    DEBIAN_FRONTEND=noninteractive apt-get -y --no-remove install "$pkg"
    installed=$(dpkg-query -W -f='${Status} ${Version}' bili-music)
    [ "$installed" = "install ok installed $version" ]
    ;;
  rpm)
    [ "$(rpm -qp --qf '%{NAME}' "$pkg")" = bili-music ] || exit 65
    version=$(rpm -qp --qf '%{EVR}.%{ARCH}' "$pkg")
    if [ -x /usr/bin/dnf ]; then
      dnf -y install "$pkg"
    elif [ -x /usr/bin/zypper ]; then
      zypper --non-interactive install "$pkg"
    else
      exit 69
    fi
    installed=$(rpm -q --qf '%{EVR}.%{ARCH}' bili-music)
    [ "$installed" = "$version" ]
    ;;
  pkg.tar.zst)
    version=$(pacman -Qp "$pkg")
    case "$version" in 'bili-music '*) ;; *) exit 65 ;; esac
    pacman --noconfirm -U "$pkg"
    installed=$(pacman -Q bili-music)
    [ "$installed" = "$version" ]
    ;;
  *) exit 65 ;;
esac
''';

import 'dart:convert';
import 'dart:io';

import 'package:bilimusic/feature/updater/data/update_repository.dart';
import 'package:bilimusic/feature/updater/domain/update_release.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const String assetUrl =
      'https://github.com/AprDeci/bili-music/releases/download/v1.8.2/'
      'bili-music-v1.8.2-arm64-v8a.apk';

  test('跳过尚未同步更新清单的镜像，全部不可用时报错', () async {
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      request.response.statusCode = request.uri.path == '/ok/appcast.xml'
          ? 200
          : 404;
      await request.response.close();
    });
    final String origin = 'http://127.0.0.1:${server.port}';
    final String missing = '$origin/missing/app-macos.dmg';
    final String ok = '$origin/ok/app-macos.dmg';
    final UpdateRepository repository = UpdateRepository();
    expect(await repository.selectMacOSMirror([missing, ok]), ok);
    await expectLater(
      repository.selectMacOSMirror([missing]),
      throwsA(isA<UpdateDownloadException>()),
    );
  });

  test('按 ABI 后缀挑 APK 资产，缺失时回退', () {
    const UpdateRelease release = UpdateRelease(
      tagName: 'v1.8.2',
      title: '',
      body: '',
      htmlUrl: '',
      assets: <UpdateAsset>[
        UpdateAsset(
          name: 'bili-music-v1.8.2-armeabi-v7a.apk',
          downloadUrl: 'https://example.com/v7a.apk',
        ),
        UpdateAsset(
          name: 'bili-music-v1.8.2-arm64-v8a.apk',
          downloadUrl: 'https://example.com/v8a.apk',
        ),
        UpdateAsset(
          name: 'bili-music-v1.8.2.ipa',
          downloadUrl: 'https://example.com/app.ipa',
        ),
      ],
    );

    expect(
      release.selectAsset(<String>['x86_64.apk', 'arm64-v8a.apk'])?.name,
      'bili-music-v1.8.2-arm64-v8a.apk',
    );
    expect(
      release.selectAsset(<String>['x86_64.apk', 'armeabi-v7a.apk'])?.name,
      'bili-music-v1.8.2-armeabi-v7a.apk',
    );
    expect(release.selectAsset(<String>['x86_64.apk']), isNull);
  });

  test('Windows 安装包后缀按架构区分，且不会误选另一个架构', () {
    const UpdateRelease release = UpdateRelease(
      tagName: 'v1.8.2',
      title: '',
      body: '',
      htmlUrl: '',
      assets: <UpdateAsset>[
        UpdateAsset(
          name: 'bilimusic-v1.8.2-windows-setup.exe',
          downloadUrl: 'https://example.com/x64.exe',
        ),
        UpdateAsset(
          name: 'bilimusic-v1.8.2-windows-arm64-setup.exe',
          downloadUrl: 'https://example.com/arm64.exe',
        ),
      ],
    );

    expect(UpdateRepository.windowsInstallerSuffixes(isArm64: true), <String>[
      'windows-arm64-setup.exe',
    ]);
    expect(UpdateRepository.windowsInstallerSuffixes(isArm64: false), <String>[
      'windows-setup.exe',
    ]);
    expect(
      release
          .selectAsset(UpdateRepository.windowsInstallerSuffixes(isArm64: true))
          ?.name,
      'bilimusic-v1.8.2-windows-arm64-setup.exe',
    );
    expect(
      release
          .selectAsset(
            UpdateRepository.windowsInstallerSuffixes(isArm64: false),
          )
          ?.name,
      'bilimusic-v1.8.2-windows-setup.exe',
    );
  });

  test('macOS 选 DMG 资产，不会误选同版本的 APK 或 IPA', () {
    const UpdateRelease release = UpdateRelease(
      tagName: 'v1.9.0',
      title: '',
      body: '',
      htmlUrl: '',
      assets: <UpdateAsset>[
        UpdateAsset(
          name: 'bili-music-v1.9.0-arm64-v8a.apk',
          downloadUrl: 'https://example.com/v8a.apk',
        ),
        UpdateAsset(
          name: 'bili-music-v1.9.0.ipa',
          downloadUrl: 'https://example.com/app.ipa',
        ),
        UpdateAsset(
          name: 'bili-music-v1.9.0-macos.dmg',
          downloadUrl: 'https://example.com/app.dmg',
        ),
      ],
    );

    // 资产名由 release 工作流的 `bili-music-${tag}-macos.dmg` 决定，改名这里会红。
    expect(
      release.selectAsset(const <String>['macos.dmg'])?.name,
      'bili-music-v1.9.0-macos.dmg',
    );
  });

  test('探测结果按延迟排序，不可达的排最后', () {
    final List<String> ordered = UpdateRepository.orderByLatency(
      <String>['slow', 'dead', 'fast'],
      <Duration?>[
        const Duration(milliseconds: 900),
        null,
        const Duration(milliseconds: 120),
      ],
    );

    expect(ordered, <String>['fast', 'slow', 'dead']);
  });

  test('CNB 探测通过时优先，即使延迟更高；失败时回退', () {
    final List<String> candidates = UpdateRepository.buildDownloadCandidates(
      assetUrl,
    );
    final String cnb = candidates.first;
    final String mirror = candidates[1];
    final String otherMirror = candidates[2];
    const Duration fast = Duration(milliseconds: 10);
    const Duration slow = Duration(milliseconds: 100);
    expect(
      UpdateRepository.orderByLatency(candidates, <Duration?>[
        slow,
        fast,
        null,
        slow,
      ]),
      <String>[cnb, mirror, assetUrl, otherMirror],
    );
    expect(
      UpdateRepository.orderByLatency(candidates, <Duration?>[
        null,
        fast,
        slow,
        slow,
      ]),
      <String>[mirror, otherMirror, assetUrl, cnb],
    );
  });

  test('从 206 的 Content-Range 或 200 的 Content-Length 取全量大小', () {
    expect(
      UpdateRepository.parseTotalBytes(
        contentRange: 'bytes 0-0/29406092',
        contentLength: '1',
      ),
      29406092,
    );
    expect(
      UpdateRepository.parseTotalBytes(contentLength: '29406092'),
      29406092,
    );
    expect(
      UpdateRepository.parseTotalBytes(
        contentRange: 'bytes 0-0/*',
        contentLength: '29406092',
      ),
      29406092,
    );
    expect(UpdateRepository.parseTotalBytes(), isNull);
  });

  test('sha256 校验值按文件内容计算', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'bilimusic-update-test',
    );
    addTearDown(() => directory.delete(recursive: true));

    final List<int> bytes = utf8.encode('bili-music');
    final File file = File('${directory.path}${Platform.pathSeparator}apk')
      ..writeAsBytesSync(bytes);

    expect(
      await UpdateRepository.sha256HexOfFile(file),
      sha256.convert(bytes).toString(),
    );
  });

  test('缓存安装包按大小与 sha256 判定是否可复用', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'bilimusic-update-cache-test',
    );
    addTearDown(() => directory.delete(recursive: true));

    final List<int> bytes = utf8.encode('bili-music-apk');
    final File file = File('${directory.path}${Platform.pathSeparator}apk')
      ..writeAsBytesSync(bytes);
    final String sha256Hex = sha256.convert(bytes).toString();

    await expectLater(
      UpdateRepository.verifyInstaller(
        file,
        UpdateAsset(
          name: 'bili-music-v1.8.2-arm64-v8a.apk',
          downloadUrl: assetUrl,
          sizeBytes: bytes.length,
          sha256Hex: sha256Hex,
        ),
      ),
      completes,
    );

    await expectLater(
      UpdateRepository.verifyInstaller(
        file,
        UpdateAsset(
          name: 'bili-music-v1.8.2-arm64-v8a.apk',
          downloadUrl: assetUrl,
          sizeBytes: bytes.length,
          sha256Hex: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
        ),
      ),
      throwsA(isA<UpdateDownloadException>()),
    );

    await expectLater(
      UpdateRepository.verifyInstaller(
        file,
        UpdateAsset(
          name: 'bili-music-v1.8.2-arm64-v8a.apk',
          downloadUrl: assetUrl,
          sizeBytes: bytes.length + 1,
          sha256Hex: sha256Hex,
        ),
      ),
      throwsA(isA<UpdateDownloadException>()),
    );
  });

  test('Android 候选去重且当前 ABI 优先', () {
    expect(UpdateRepository.androidApkSuffixes(current: 'arm64-v8a'), <String>[
      'arm64-v8a.apk',
      'armeabi-v7a.apk',
    ]);
    expect(UpdateRepository.androidApkSuffixes(current: 'x86_64'), <String>[
      'x86_64.apk',
      'arm64-v8a.apk',
      'armeabi-v7a.apk',
    ]);
  });
}

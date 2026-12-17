import 'package:bilimusic/common/components/settings_group.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/feature/updater/domain/updater_state.dart';
import 'package:bilimusic/feature/updater/logic/update_checker.dart';
import 'package:bilimusic/feature/updater/logic/updater_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutSettingsPage extends StatelessWidget {
  const AboutSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final String issueUrl = 'https://github.com/AprDeci/bili-music/issues/new';
    final String sourceCodeUrl = 'https://github.com/AprDeci/bili-music';

    return Scaffold(
      appBar: AppBar(title: const Text('关于')),
      body: SettingsList(
        children: <Widget>[
          const AboutHero(),
          const SizedBox(height: 24),
          SettingsGroup(
            title: '版本与更新',
            children: <Widget>[
              FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snapshot) {
                  final PackageInfo? info = snapshot.data;
                  return SettingsTile(
                    icon: HugeIcons.strokeRoundedGitCommit,
                    title: '版本信息',
                    value: info == null
                        ? (snapshot.hasError ? '读取失败' : '读取中')
                        : '${info.version}+${info.buildNumber}',
                  );
                },
              ),
              Consumer(
                builder: (context, ref, _) {
                  final signed =
                      PlatformUtil.isWindows &&
                      ref.watch(windowsUpdateServiceProvider).isEnabled;
                  final state = signed
                      ? ref.watch(updaterControllerProvider)
                      : const UpdaterState();
                  return SettingsTile(
                    icon: HugeIcons.strokeRoundedSystemUpdate01,
                    title: switch (state.phase) {
                      UpdatePhase.downloading => '取消下载更新',
                      UpdatePhase.readyToInstall => '重启并更新',
                      UpdatePhase.installing => '正在安装更新',
                      _ => '检查更新',
                    },
                    value: state.phase == UpdatePhase.downloading
                        ? '${state.percent}%'
                        : null,
                    onTap: state.phase == UpdatePhase.downloading
                        ? ref
                              .read(updaterControllerProvider.notifier)
                              .cancelWindowsDownload
                        : () => UpdateChecker.checkAndPrompt(
                            context,
                            manual: true,
                          ),
                  );
                },
              ),
            ],
          ),
          SettingsGroup(
            title: '反馈与开源',
            children: <Widget>[
              SettingsTile(
                icon: HugeIcons.strokeRoundedBubbleChatQuestion,
                title: '问题反馈',
                onTap: () => launchUrl(Uri.parse(issueUrl)),
              ),
              SettingsTile(
                icon: HugeIcons.strokeRoundedSourceCode,
                title: '源代码',
                onTap: () => launchUrl(Uri.parse(sourceCodeUrl)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AboutHero extends StatelessWidget {
  const AboutHero({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: [
        SizedBox(
          width: 100,
          height: 100,
          child: Image.asset('assets/icons/icon3.png'),
        ),
        const SizedBox(height: 24),
        Text(
          'Bili-Music',
          style: theme.textTheme.titleMedium?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 8),
        Text('Bilibili 音乐播放器', style: theme.textTheme.bodySmall),
      ],
    );
  }
}

import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/meting/domain/meting_server.dart';
import 'package:bilimusic/feature/meting/domain/meting_source_preference.dart';
import 'package:bilimusic/feature/meting/domain/meting_source_rule.dart';
import 'package:bilimusic/feature/meting/logic/meting_source_preference_logic.dart';
import 'package:bilimusic/feature/meting/ui/meting_source_rule_dialog.dart';
import 'package:bilimusic/feature/player/domain/player_audio_quality_preference.dart';
import 'package:bilimusic/feature/player/logic/playback/player_audio_quality_preference_logic.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_settings_logic.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/logic/playback/player_settings_logic.dart';
import 'package:bilimusic/feature/setting/ui/settings_group.dart';
import 'package:bilimusic/router/util/player_style_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

class PlayerSettingsPage extends ConsumerWidget {
  const PlayerSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final bool allowMixWithOthers = ref.watch(playerSettingsLogicProvider);
    final bool preferMetadata = ref.watch(playerDisplaySettingsLogicProvider);
    final PlayerAudioQualityPreference audioQualityPreference = ref.watch(
      playerAudioQualityPreferenceLogicProvider,
    );
    final MetingSourcePreference sourcePreference = ref.watch(
      metingSourcePreferenceLogicProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('播放器设置')),
      body: SettingsList(
        children: <Widget>[
          if (!AppLayout.isDesktopPlatform &&
              AppLayoutScope.of(context) != AppLayout.car)
            SettingsGroup(
              children: <Widget>[
                SettingsTile(
                  icon: HugeIcons.strokeRoundedScanImage,
                  title: '播放器风格',
                  onTap: () => openPlayerStylePage(context),
                ),
              ],
            ),
          SettingsGroup(
            title: '播放与音质',
            children: <Widget>[
              if (PlatformUtil.isMobile)
                SwitchListTile.adaptive(
                  secondary: const SettingsIcon(
                    HugeIcons.strokeRoundedAudioWave02,
                  ),
                  title: const Text('允许与其他应用同时播放'),
                  subtitle: Text('重启后生效', style: theme.textTheme.bodySmall),
                  value: allowMixWithOthers,
                  onChanged: (bool value) async {
                    await ref
                        .read(playerSettingsLogicProvider.notifier)
                        .setAllowMixWithOthers(value);
                  },
                ),
              SettingsTile(
                icon: HugeIcons.strokeRoundedAudioWave01,
                title: '默认音质',
                value: audioQualityPreference.title,
                onTap: () => _showAudioQualitySheet(context, ref),
              ),
            ],
          ),
          SettingsGroup(
            title: '曲目信息显示',
            children: <Widget>[
              SwitchListTile.adaptive(
                secondary: const SettingsIcon(HugeIcons.strokeRoundedScanImage),
                title: const Text('优先使用元信息'),
                subtitle: Text(
                  '默认显示元信息中的封面、歌曲名和歌手，双击封面可切换为 B站信息',
                  style: theme.textTheme.bodySmall,
                ),
                value: preferMetadata,
                onChanged: (bool value) async {
                  await ref
                      .read(playerDisplaySettingsLogicProvider.notifier)
                      .setPreferMetadata(value);
                },
              ),
            ],
          ),
          SettingsGroup(
            title: '歌词源',
            children: <Widget>[
              SettingsTile(
                icon: HugeIcons.strokeRoundedMusicNote01,
                title: '默认音源',
                value: sourcePreference.defaultServer.label,
                onTap: () => _showDefaultServerSheet(
                  context,
                  ref,
                  sourcePreference.defaultServer,
                ),
              ),
              ExpansionTile(
                trailing: const SettingsExpansionIcon(),
                shape: const Border(),
                collapsedShape: const Border(),
                title: const Text('关键词规则'),
                children: <Widget>[
                  if (sourcePreference.rules.isEmpty)
                    ListTile(
                      title: const Text('暂无规则'),
                      subtitle: Text(
                        '在歌词搜索面板点「添加规则」即可添加',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  for (final MetingSourceRule rule in sourcePreference.rules)
                    ListTile(
                      dense: true,
                      title: Text(rule.keyword),
                      subtitle: Text(rule.server.label),
                      trailing: IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const SettingsIcon(
                          HugeIcons.strokeRoundedDelete02,
                        ),
                        tooltip: '删除',
                        onPressed: () => ref
                            .read(metingSourcePreferenceLogicProvider.notifier)
                            .removeRule(rule),
                      ),
                    ),
                  SettingsTile(
                    icon: HugeIcons.strokeRoundedAdd01,
                    title: '添加规则',
                    onTap: () => _addRule(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _showAudioQualitySheet(BuildContext context, WidgetRef ref) async {
  final ThemeData theme = Theme.of(context);
  final PlayerAudioQualityPreference currentPreference = ref.read(
    playerAudioQualityPreferenceLogicProvider,
  );
  const List<PlayerAudioQualityPreference> preferences =
      <PlayerAudioQualityPreference>[
        PlayerAudioQualityPreference.auto,
        PlayerAudioQualityPreference.hires,
        PlayerAudioQualityPreference.k192,
        PlayerAudioQualityPreference.k132,
      ];

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) {
      return SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: preferences.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (BuildContext context, int index) {
            final PlayerAudioQualityPreference preference = preferences[index];
            final bool isSelected = preference == currentPreference;
            return ListTile(
              tileColor: isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.1)
                  : null,
              title: Text(preference.title),
              subtitle: Text(preference.description),
              trailing: isSelected
                  ? SettingsIcon(
                      HugeIcons.strokeRoundedTick01,
                      color: theme.colorScheme.primary,
                    )
                  : null,
              onTap: () async {
                Navigator.of(context).pop();
                await ref
                    .read(playerControllerProvider.notifier)
                    .setAudioQualityPreference(preference);
              },
            );
          },
        ),
      );
    },
  );
}

Future<void> _showDefaultServerSheet(
  BuildContext context,
  WidgetRef ref,
  MetingServer currentServer,
) async {
  final ThemeData theme = Theme.of(context);

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) {
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          shrinkWrap: true,
          children: <Widget>[
            for (final MetingServer server in MetingServer.values)
              ListTile(
                tileColor: server == currentServer
                    ? theme.colorScheme.primary.withValues(alpha: 0.1)
                    : null,
                title: Text(server.label),
                trailing: server == currentServer
                    ? SettingsIcon(
                        HugeIcons.strokeRoundedTick01,
                        color: theme.colorScheme.primary,
                      )
                    : null,
                onTap: () async {
                  Navigator.of(context).pop();
                  await ref
                      .read(metingSourcePreferenceLogicProvider.notifier)
                      .setDefaultServer(server);
                },
              ),
          ],
        ),
      );
    },
  );
}

Future<void> _addRule(BuildContext context, WidgetRef ref) async {
  final MetingSourceRule? rule = await showMetingSourceRuleDialog(
    context: context,
    initialKeyword: '',
    initialServer: ref.read(metingSourcePreferenceLogicProvider).defaultServer,
  );
  if (rule == null) {
    return;
  }

  await ref
      .read(metingSourcePreferenceLogicProvider.notifier)
      .upsertRule(keyword: rule.keyword, server: rule.server);
}

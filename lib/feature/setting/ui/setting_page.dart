import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/common/util/platform_util.dart';
import 'package:bilimusic/core/cache/cache_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/setting/ui/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  late Future<int> _cacheSizeFuture;

  @override
  void initState() {
    super.initState();
    _cacheSizeFuture = CacheUtil.getTotalCacheSizeBytes();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLayout layout = AppLayoutScope.of(context);

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: layout != AppLayout.car),
      body: SettingsList(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Semantics(
              header: true,
              child: Text(
                '设置',
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SettingsGroup(
            title: '偏好',
            children: <Widget>[
              SettingsTile(
                icon: HugeIcons.strokeRoundedPalette,
                title: '外观设置',
                onTap: () => context.push('/settings/theme'),
              ),
              SettingsTile(
                icon: HugeIcons.strokeRoundedPlayCircle,
                title: '播放器设置',
                onTap: () => context.push('/settings/player'),
              ),
              if (PlatformUtil.isDesktop)
                SettingsTile(
                  icon: HugeIcons.strokeRoundedCommand,
                  title: '快捷键设置',
                  onTap: () => context.push('/settings/hotkeys'),
                ),
            ],
          ),
          SettingsGroup(
            title: '数据与存储',
            children: <Widget>[
              SettingsTile(
                icon: HugeIcons.strokeRoundedArrowDataTransferVertical,
                title: '数据导入导出',
                onTap: () => context.push('/settings/app-transfer'),
              ),
              FutureBuilder<int>(
                future: _cacheSizeFuture,
                builder: (context, snapshot) => SettingsTile(
                  icon: HugeIcons.strokeRoundedDatabase,
                  title: '缓存管理',
                  value: snapshot.hasData ? formatBytes(snapshot.data!) : null,
                  onTap: () async {
                    await context.push('/settings/cache');
                    if (mounted) {
                      setState(() {
                        _cacheSizeFuture = CacheUtil.getTotalCacheSizeBytes();
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          SettingsGroup(
            title: '应用',
            children: <Widget>[
              SettingsTile(
                icon: HugeIcons.strokeRoundedInformationCircle,
                title: '关于',
                onTap: () => context.push('/settings/about'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

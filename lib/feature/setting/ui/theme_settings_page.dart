import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/core/theme/theme_catalog.dart';
import 'package:bilimusic/core/theme/theme_logic.dart';
import 'package:bilimusic/core/theme/theme_ui_model.dart';
import 'package:bilimusic/feature/setting/logic/appearance_setting_logic.dart';
import 'package:bilimusic/feature/setting/logic/car_ui_setting_logic.dart';
import 'package:bilimusic/feature/setting/ui/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

class ThemeSettingsPage extends ConsumerWidget {
  const ThemeSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeUiModel themeState = ref.watch(themeLogicProvider);
    final bool carUi = ref.watch(carUiSettingLogicProvider);
    final bool useCarLayout = AppLayoutScope.of(context) == AppLayout.car;
    final bool useGlassBar = ref.watch(appearanceSettingLogicProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('外观设置')),
      body: SettingsList(
        children: <Widget>[
          if (!AppLayout.isDesktopPlatform)
            SettingsGroup(
              title: '界面与布局',
              children: <Widget>[
                SwitchListTile.adaptive(
                  title: const Text('启用车机 UI'),
                  subtitle: const Text('横屏使用常驻播放区与大按钮，竖屏使用移动端布局'),
                  secondary: const SettingsIcon(HugeIcons.strokeRoundedCar01),
                  value: carUi,
                  onChanged: (bool value) async {
                    try {
                      await ref
                          .read(carUiSettingLogicProvider.notifier)
                          .setEnabled(value);
                    } on Object {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('车机 UI 设置保存失败，请重试')),
                        );
                      }
                    }
                  },
                ),
                if (!useCarLayout)
                  SwitchListTile.adaptive(
                    title: const Text('启用玻璃导航栏/播放栏'),
                    value: useGlassBar,
                    onChanged: (bool value) async {
                      await ref
                          .read(appearanceSettingLogicProvider.notifier)
                          .setUseGlassBar(value);
                    },
                  ),
              ],
            ),
          RadioGroup<ThemeMode>(
            groupValue: themeState.themeMode,
            onChanged: (ThemeMode? value) {
              if (value != null) {
                ref.read(themeLogicProvider.notifier).setThemeMode(value);
              }
            },
            child: SettingsGroup(
              title: '主题模式',
              children: <Widget>[
                for (final ThemeMode mode in ThemeMode.values)
                  RadioListTile<ThemeMode>(
                    value: mode,
                    title: Text(switch (mode) {
                      ThemeMode.system => '跟随系统',
                      ThemeMode.light => '浅色',
                      ThemeMode.dark => '深色',
                    }),
                  ),
              ],
            ),
          ),
          if (!useCarLayout)
            RadioGroup<String>(
              groupValue: themeState.themeVariantId,
              onChanged: (String? value) {
                if (value != null) {
                  ref.read(themeLogicProvider.notifier).setThemeVariant(value);
                }
              },
              child: SettingsGroup(
                title: '主题颜色',
                children: <Widget>[
                  for (final ThemeDefinition definition in themeCatalog)
                    RadioListTile<String>(
                      value: definition.id,
                      title: Text(definition.label),
                      secondary: _ThemePreviewDot(color: definition.seedColor),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemePreviewDot extends StatelessWidget {
  const _ThemePreviewDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

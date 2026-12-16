import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class SettingsList extends StatelessWidget {
  const SettingsList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: children,
          ),
        ),
      ),
    );
  }
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (title case final String title)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          Card(
            color:
                theme.brightness == Brightness.light &&
                    CardTheme.of(context).color == theme.scaffoldBackgroundColor
                ? const Color(0xFFFAFAFA)
                : null,
            margin: EdgeInsets.zero,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            clipBehavior: Clip.antiAlias,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
            ),
            child: ListTileTheme.merge(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              horizontalTitleGap: 12,
              minLeadingWidth: 20,
              minTileHeight: 52,
              iconColor: colors.onSurfaceVariant,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.title,
    required this.icon,
    this.value,
    this.onTap,
  });

  final String title;
  final List<List<dynamic>> icon;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return ListTile(
      leading: SettingsIcon(icon),
      title: Text(title),
      onTap: onTap,
      trailing: value == null && onTap == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (value case final String value)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 108),
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (onTap != null) const SettingsChevron(),
              ],
            ),
    );
  }
}

class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key, this.size = 20, this.color});

  final List<List<dynamic>> icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return HugeIcon(icon: icon, size: size, strokeWidth: 1.8, color: color);
  }
}

class SettingsChevron extends StatelessWidget {
  const SettingsChevron({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsIcon(
      Directionality.of(context) == TextDirection.rtl
          ? HugeIcons.strokeRoundedArrowLeft01
          : HugeIcons.strokeRoundedArrowRight01,
      size: 16,
    );
  }
}

class SettingsExpansionIcon extends StatelessWidget {
  const SettingsExpansionIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final ExpansibleController controller = ExpansibleController.of(context);
    return ListenableBuilder(
      listenable: controller,
      child: const SettingsIcon(HugeIcons.strokeRoundedArrowDown01, size: 16),
      builder: (context, child) => AnimatedRotation(
        turns: controller.isExpanded ? 0.5 : 0,
        duration: const Duration(milliseconds: 200),
        child: child,
      ),
    );
  }
}

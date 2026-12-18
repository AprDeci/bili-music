import 'package:bilimusic/common/components/desktop/desktop_side_panel.dart';
import 'package:bilimusic/feature/player/domain/player_assets.dart';
import 'package:bilimusic/feature/player/domain/player_style.dart';
import 'package:bilimusic/feature/player/logic/display/player_style_logic.dart';
import 'package:bilimusic/feature/player/ui/components/player_style_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const double desktopControlDeckHeight = 84;

Future<void> showDesktopPlayerStylePanel(BuildContext context) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      pageBuilder: (context, animation, _) => SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          12,
          12,
          12,
          desktopControlDeckHeight,
        ),
        child: Align(
          alignment: Alignment.topRight,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.1, 0),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
            child: const DesktopPlayerStylePanel(),
          ),
        ),
      ),
    );

class DesktopPlayerStylePanel extends ConsumerWidget {
  const DesktopPlayerStylePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final selected = ref.watch(desktopPlayerStyleLogicProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = ((constraints.maxHeight - 160) * .9 + 40).clamp(
          260.0,
          420.0,
        );
        return DesktopSidePanel(
          width: width,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('播放器风格', style: theme.textTheme.titleMedium),
              const SizedBox(height: 14),
              for (final style in DesktopPlayerStyle.values) ...[
                if (style != DesktopPlayerStyle.values.first)
                  const SizedBox(height: 14),
                Semantics(
                  selected: selected == style,
                  button: true,
                  child: InkWell(
                    onTap: () async {
                      final logic = ref.read(
                        desktopPlayerStyleLogicProvider.notifier,
                      );
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.of(context).pop();
                      try {
                        await logic.setStyle(style);
                      } on Object {
                        if (messenger.mounted) {
                          messenger.showSnackBar(
                            const SnackBar(content: Text('播放器风格保存失败，请重试')),
                          );
                        }
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StylePreview(
                          style: style,
                          selected: selected == style,
                        ),
                        const SizedBox(height: 6),
                        Text(switch (style) {
                          DesktopPlayerStyle.classic => '经典',
                          DesktopPlayerStyle.vinyl => '彩胶',
                        }, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StylePreview extends StatelessWidget {
  const _StylePreview({required this.style, required this.selected});

  final DesktopPlayerStyle style;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final preview = switch (style) {
      DesktopPlayerStyle.classic => PlayerAssets.desktopClassicPreview,
      DesktopPlayerStyle.vinyl => PlayerAssets.desktopVinylPreview,
    };
    return AspectRatio(
      aspectRatio: 1.8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              preview.path,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            if (selected) const PlayerStyleCheck(),
          ],
        ),
      ),
    );
  }
}

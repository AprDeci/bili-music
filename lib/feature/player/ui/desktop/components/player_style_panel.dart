import 'package:bilimusic/common/components/cached_image.dart';
import 'package:bilimusic/common/components/desktop/desktop_side_panel.dart';
import 'package:bilimusic/feature/player/domain/player_style.dart';
import 'package:bilimusic/feature/player/logic/display/player_style_logic.dart';
import 'package:bilimusic/feature/player/ui/desktop/components/vinyl_backdrop.dart';
import 'package:bilimusic/feature/player/logic/display/player_cover_color_provider.dart';
import 'package:bilimusic/feature/player/logic/display/player_display_provider.dart';
import 'package:bilimusic/feature/player/ui/components/player_dynamic_backdrop.dart';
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
    return DesktopSidePanel(
      width: (MediaQuery.sizeOf(context).width * .48).clamp(340, 500),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('播放器风格', style: theme.textTheme.titleMedium),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 14,
            children: [
              for (final style in DesktopPlayerStyle.values)
                FractionallySizedBox(
                  widthFactor: .48,
                  child: Semantics(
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
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StylePreview extends ConsumerWidget {
  const _StylePreview({required this.style, required this.selected});

  final DesktopPlayerStyle style;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final display = ref.watch(playerDisplayProvider);
    final color = ref.watch(playerCoverColorControllerProvider);
    final vinyl = style == DesktopPlayerStyle.vinyl;
    return AspectRatio(
      aspectRatio: 1.8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (vinyl)
              VinylBackdrop(
                color: color,
                coverUrl: display.coverUrl ?? '',
                playing: false,
                preview: true,
              )
            else
              PlayerDynamicBackdrop(
                baseColor: color,
                variant: PlayerBackdropVariant.desktop,
              ),
            Row(
              children: [
                if (!vinyl)
                  Expanded(
                    child: FractionallySizedBox(
                      widthFactor: .62,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: CommonCachedImage(
                            imageUrl: display.coverUrl,
                            thumbnailHeight: 76,
                            fit: BoxFit.cover,
                            fallbackIcon: Icons.music_note_rounded,
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: vinyl ? 18 : 0),
                    child: Column(
                      crossAxisAlignment: vinyl
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final width
                            in vinyl
                                ? [.46, .3, .68, .86, .76, .58]
                                : [.38, .52, .68, .56, .42])
                          FractionallySizedBox(
                            widthFactor: width,
                            child: Container(
                              margin: EdgeInsets.only(
                                top: vinyl && width == .68 ? 10 : 3,
                                bottom: 3,
                              ),
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                color: vinyl && width == .68
                                    ? color ?? colors.primary
                                    : colors.onSurface.withValues(
                                        alpha: width == .68 ? .8 : .24,
                                      ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (vinyl) const Spacer(),
              ],
            ),
            if (selected)
              Positioned(
                top: 7,
                right: 7,
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: colors.primary,
                  child: Icon(
                    Icons.check_rounded,
                    color: colors.onPrimary,
                    size: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:bilimusic/common/bm_icons.dart';
import 'package:bilimusic/common/components/badged_icon_button.dart';
import 'package:bilimusic/feature/fm/logic/fm_controller.dart';
import 'package:bilimusic/feature/fm/ui/fm_controls.dart';
import 'package:bilimusic/feature/player/domain/audio_stream_info.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:bilimusic/feature/player/logic/player_controller.dart';
import 'package:bilimusic/feature/player/ui/components/player_quality_badge.dart';
import 'package:bilimusic/feature/player/logic/utils/player_ui_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

class PlayerToolBar extends ConsumerWidget {
  const PlayerToolBar({
    super.key,
    required this.state,
    required this.item,
    required this.commentCount,
    required this.canOpenJumpPanel,
    required this.onPartTap,
    required this.onOpenCollectionSheet,
    required this.onOpenComments,
  });

  final PlayerState state;
  final PlayableItem? item;
  final int? commentCount;
  final bool canOpenJumpPanel;
  final VoidCallback? onPartTap;
  final VoidCallback? onOpenCollectionSheet;
  final VoidCallback? onOpenComments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool hasItem = item != null;
    final List<AudioQualityOption> availableQualities =
        state.audioStream?.availableQualities ?? const <AudioQualityOption>[];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: <Widget>[
        _PlayerPartToolButton(
          item: item,
          isEnabled: canOpenJumpPanel,
          onTap: onPartTap,
        ),
        _PlayerToolButton(
          icon: HugeIcon(icon: HugeIcons.strokeRoundedFolderAdd),
          isEnabled: hasItem,
          onTap: onOpenCollectionSheet,
        ),
        if (ref.watch(fmControllerProvider.select((fm) => fm.active)))
          const Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: FmFeedbackControls(compact: true),
            ),
          ),
        _PlayerQualityToolButton(
          qualities: availableQualities,
          isEnabled: hasItem && availableQualities.isNotEmpty,
        ),
        _PlayerCommentToolButton(
          commentCount: commentCount,
          isEnabled: hasItem,
          onTap: onOpenComments,
        ),
      ],
    );
  }
}

class _PlayerCommentToolButton extends StatelessWidget {
  const _PlayerCommentToolButton({
    required this.commentCount,
    required this.isEnabled,
    this.onTap,
  });

  final int? commentCount;
  final bool isEnabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String? badgeLabel = formatCommentBadgeCount(commentCount);

    return BadgedIconButton(
      noBadgeIcon: const Center(
        child: HugeIcon(icon: HugeIcons.strokeRoundedComment01, size: 21),
      ),
      badgeIcon: const Icon(BmIcons.commentWithBadge, size: 26),
      badge: badgeLabel,
      onPressed: isEnabled ? onTap : null,
    );
  }
}

class _PlayerQualityToolButton extends ConsumerWidget {
  const _PlayerQualityToolButton({
    required this.qualities,
    required this.isEnabled,
  });

  final List<AudioQualityOption> qualities;
  final bool isEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String badgeLabel = qualityBadgeLabel(qualities: qualities);
    return IconButton(
      onPressed: !isEnabled
          ? null
          : () => _showPlayerQualitySheet(
              context: context,
              ref: ref,
              qualities: qualities,
            ),
      icon: PlayerQualityBadge(label: badgeLabel),
    );
  }
}

Future<void> _showPlayerQualitySheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<AudioQualityOption> qualities,
}) async {
  final ThemeData theme = Theme.of(context);
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: theme.colorScheme.surface,
    builder: (BuildContext context) {
      return SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          itemCount: qualities.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (BuildContext context, int index) {
            final AudioQualityOption option = qualities[index];
            final bool isSelected = option.isSelected;
            return ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              tileColor: isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.1)
                  : null,
              title: Text(
                option.label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              trailing: isSelected
                  ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                  : const Icon(Icons.play_arrow_rounded),
              onTap: () async {
                Navigator.of(context).pop();
                await ref
                    .read(playerControllerProvider.notifier)
                    .switchCurrentAudioQuality(option.qualityId);
              },
            );
          },
        ),
      );
    },
  );
}

class _PlayerPartToolButton extends ConsumerWidget {
  const _PlayerPartToolButton({
    required this.item,
    required this.isEnabled,
    this.onTap,
  });

  final PlayableItem? item;
  final bool isEnabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? badge = ref.watch(
      playerControllerProvider.select(
        (PlayerState state) => formatJumpBadge(
          item: state.currentItem ?? item,
          chapters: state.chapters,
          position: state.position,
        ),
      ),
    );

    return BadgedIconButton(
      noBadgeIcon: const HugeIcon(icon: HugeIcons.strokeRoundedListVideo),
      badgeIcon: const Icon(BmIcons.partListWithBadge, size: 26),
      badge: badge,
      onPressed: isEnabled ? onTap : null,
    );
  }
}

class _PlayerToolButton extends StatelessWidget {
  const _PlayerToolButton({
    required this.icon,
    required this.isEnabled,
    this.onTap,
  });

  final Widget icon;
  final bool isEnabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Color foregroundColor = isEnabled
        ? colorScheme.onSurface
        : colorScheme.onSurface.withValues(alpha: 0.38);
    return SizedBox(
      width: 40,
      height: 40,
      child: InkResponse(
        onTap: isEnabled ? onTap : null,
        radius: 24,
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: IconTheme.merge(
              data: IconThemeData(size: 24, color: foregroundColor),
              child: icon,
            ),
          ),
        ),
      ),
    );
  }
}

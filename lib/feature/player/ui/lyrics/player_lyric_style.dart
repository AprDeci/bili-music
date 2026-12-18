import 'package:bilimusic/feature/player/domain/player_lyric_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lyric/flutter_lyric.dart';

LyricPreset buildPlayerLyricPreset({
  required ThemeData theme,
  required PlayerLyricSettings settings,
  Color? activeColor,
  bool reduceMotion = false,
  bool immersive = false,
  bool vinyl = false,
  bool landscape = false,
}) {
  final ColorScheme colors = activeColor == null || immersive
      ? theme.colorScheme
      : ColorScheme.fromSeed(
          seedColor: activeColor,
          brightness: theme.brightness,
        );
  final Color highlightColor = switch (settings.colorMode) {
    PlayerLyricColorMode.cover =>
      landscape
          ? colors.onSurface
          : immersive
          ? activeColor ?? Colors.white
          : colors.primary,
    PlayerLyricColorMode.theme => theme.colorScheme.primary,
    PlayerLyricColorMode.custom => Color(settings.customColor),
  };
  final PlayerLyricMotion motion = reduceMotion
      ? PlayerLyricMotion.off
      : settings.motion;
  const LyricPreset base = LyricPresets.appleMusic;
  final LyricPreset preset = base.copyWith(
    textStyle: base.textStyle.copyWith(
      fontSize: 30 * settings.fontScale,
      color: colors.onSurface.withValues(alpha: settings.textOpacity),
    ),
    activeTextStyle: TextStyle(
      fontSize: settings.activeFontSize,
      fontWeight: settings.activeFontWeight == 700
          ? null
          : FontWeight.values[settings.activeFontWeight ~/ 100 - 1],
      color:
          settings.activeTextColor == null && settings.activeTextOpacity == null
          ? null
          : (settings.activeTextColor == null
                    ? theme.colorScheme.onSurface
                    : Color(settings.activeTextColor!))
                .withValues(
                  alpha: settings.activeTextOpacity ?? settings.textOpacity,
                ),
    ),
    translationTextStyle: base.translationTextStyle.copyWith(
      fontSize: settings.translationFontSize ?? 16 * settings.fontScale,
      color: colors.onSurface.withValues(alpha: 0.7),
    ),
    activeTranslationTextStyle: base.activeTranslationTextStyle.copyWith(
      fontSize: settings.activeTranslationFontSize,
      color: highlightColor,
    ),
    textAlign: switch (settings.alignment) {
      PlayerLyricAlignment.start => TextAlign.start,
      PlayerLyricAlignment.center => TextAlign.center,
      PlayerLyricAlignment.end => TextAlign.end,
    },
    contentAlignment: switch (settings.contentAlignment ?? settings.alignment) {
      PlayerLyricAlignment.start => LyricContentAlignment.start,
      PlayerLyricAlignment.center => LyricContentAlignment.center,
      PlayerLyricAlignment.end => LyricContentAlignment.end,
    },
    displayMode: switch (settings.displayMode) {
      PlayerLyricDisplayMode.scrollable => LyricDisplayMode.scrollable,
      PlayerLyricDisplayMode.activeLine => LyricDisplayMode.activeLine,
    },
    layoutMode: switch (settings.layoutMode) {
      PlayerLyricLayoutMode.fixed => LyricLayoutMode.fixed,
      PlayerLyricLayoutMode.dualStyle => LyricLayoutMode.dualStyle,
    },
    padding: EdgeInsets.symmetric(horizontal: settings.horizontalPadding),
    lineSpacing: settings.lineSpacing,
    translationSpacing: settings.translationSpacing,
    activeAnchor: _buildAnchor(
      settings.activeAnchorUnit,
      settings.activeAnchorPosition,
      settings.activeAnchorTarget,
    ),
    selectionAnchor: _buildAnchor(
      settings.selectionAnchorUnit,
      settings.selectionAnchorPosition,
      settings.selectionAnchorTarget,
    ),
    selectedTextColor: colors.onSurface,
    selectedTranslationTextColor: colors.onSurface,
    highlight: LyricHighlight.solid(
      highlightColor,
      tailFadeWidth: base.highlight.tailFadeWidth,
    ),
    countdown: motion == PlayerLyricMotion.off
        ? const LyricCountdown.none()
        : base.countdown.copyWith(
            color: highlightColor,
            breathDuration: motion == PlayerLyricMotion.reduced
                ? Duration.zero
                : base.countdown.breathDuration,
          ),
    scrollAnimation: switch (motion) {
      PlayerLyricMotion.full => base.scrollAnimation,
      PlayerLyricMotion.reduced => const LyricScrollAnimation.fixed(
        duration: Duration(milliseconds: 240),
      ),
      PlayerLyricMotion.off => const LyricScrollAnimation.none(),
    },
    lineTransition: motion == PlayerLyricMotion.full
        ? base.lineTransition
        : const LyricLineTransition.none(),
    lineMotion: motion == PlayerLyricMotion.full
        ? base.lineMotion
        : const LyricLineMotion(),
    wordEffects: switch (motion) {
      PlayerLyricMotion.full => base.wordEffects,
      PlayerLyricMotion.reduced => const LyricWordEffects(simulateTiming: true),
      PlayerLyricMotion.off => const LyricWordEffects(),
    },
    distanceBlur: motion == PlayerLyricMotion.full
        ? base.distanceBlur
        : const LyricDistanceBlur(),
  );
  const defaults = PlayerLyricSettings();
  if (landscape) {
    return preset.copyWith(
      padding: settings.horizontalPadding == defaults.horizontalPadding
          ? EdgeInsets.zero
          : preset.padding,
      textStyle: preset.textStyle.copyWith(
        fontSize: 23 * settings.fontScale,
        fontWeight: FontWeight.w700,
        color: colors.onSurface.withValues(
          alpha: settings.textOpacity == defaults.textOpacity
              ? .38
              : settings.textOpacity,
        ),
      ),
      lineSpacing: settings.lineSpacing == defaults.lineSpacing
          ? 18
          : settings.lineSpacing,
      edgeFade: const LyricEdgeFade.fraction(top: .22, bottom: .32),
      distanceBlur: const LyricDistanceBlur(),
    );
  }
  if (vinyl) {
    return preset.copyWith(
      padding: settings.horizontalPadding == defaults.horizontalPadding
          ? EdgeInsets.zero
          : preset.padding,
      textStyle: preset.textStyle.copyWith(
        fontSize: 18 * settings.fontScale,
        fontWeight: FontWeight.w400,
      ),
      lineSpacing: settings.lineSpacing == defaults.lineSpacing
          ? 10
          : settings.lineSpacing,
      activeAnchor:
          settings.activeAnchorUnit == PlayerLyricAnchorUnit.fraction &&
              settings.activeAnchorPosition == defaults.activeAnchorPosition
          ? _buildAnchor(
              PlayerLyricAnchorUnit.pixels,
              22 * settings.fontScale,
              settings.activeAnchorTarget,
            )
          : preset.activeAnchor,
      edgeFade: const LyricEdgeFade.fraction(top: 0.025, bottom: 0.48),
      distanceBlur: const LyricDistanceBlur(),
    );
  }
  if (!immersive) return preset;

  final Color inactive = Colors.white.withValues(alpha: settings.textOpacity);
  final Color current = settings.activeTextColor == null
      ? Colors.white
      : Color(settings.activeTextColor!);
  final double translationSize =
      settings.translationFontSize ?? 18 * settings.fontScale;
  return preset.copyWith(
    padding: settings.horizontalPadding == defaults.horizontalPadding
        ? EdgeInsets.zero
        : preset.padding,
    layoutMode: LyricLayoutMode.dualStyle,
    textStyle: preset.textStyle.copyWith(
      fontSize: 20 * settings.fontScale,
      fontWeight: FontWeight.w400,
      color: inactive,
    ),
    activeTextStyle: TextStyle(
      fontSize: settings.activeFontSize ?? 25 * settings.fontScale,
      fontWeight: FontWeight.values[settings.activeFontWeight ~/ 100 - 1],
      color: current.withValues(
        alpha: settings.activeTextOpacity ?? settings.textOpacity,
      ),
    ),
    translationTextStyle: preset.translationTextStyle.copyWith(
      fontSize: translationSize,
      fontWeight: FontWeight.w400,
      color: inactive,
    ),
    activeTranslationTextStyle: TextStyle(
      fontSize: settings.activeTranslationFontSize ?? translationSize,
      fontWeight: FontWeight.w400,
      color: Colors.white,
    ),
    activeAnchor: _buildAnchor(
      settings.activeAnchorUnit,
      settings.activeAnchorUnit == PlayerLyricAnchorUnit.fraction &&
              settings.activeAnchorPosition == defaults.activeAnchorPosition
          ? 0.22
          : settings.activeAnchorPosition,
      settings.activeAnchorTarget,
    ),
    edgeFade: const LyricEdgeFade.fraction(top: 0.14, bottom: 0.45),
    distanceBlur: const LyricDistanceBlur(),
  );
}

LyricAnchor _buildAnchor(
  PlayerLyricAnchorUnit unit,
  double position,
  PlayerLyricAnchorTarget target,
) {
  final LyricAnchorTarget lyricTarget = switch (target) {
    PlayerLyricAnchorTarget.mainText => LyricAnchorTarget.mainText,
    PlayerLyricAnchorTarget.translationText =>
      LyricAnchorTarget.translationText,
    PlayerLyricAnchorTarget.lineCenter => LyricAnchorTarget.lineCenter,
  };
  return switch (unit) {
    PlayerLyricAnchorUnit.fraction => LyricAnchor.fraction(
      position,
      target: lyricTarget,
    ),
    PlayerLyricAnchorUnit.pixels => LyricAnchor.pixels(
      position,
      target: lyricTarget,
    ),
  };
}

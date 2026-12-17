// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_style_logic.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(DesktopPlayerStyleLogic)
final desktopPlayerStyleLogicProvider = DesktopPlayerStyleLogicProvider._();

final class DesktopPlayerStyleLogicProvider
    extends $NotifierProvider<DesktopPlayerStyleLogic, DesktopPlayerStyle> {
  DesktopPlayerStyleLogicProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'desktopPlayerStyleLogicProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$desktopPlayerStyleLogicHash();

  @$internal
  @override
  DesktopPlayerStyleLogic create() => DesktopPlayerStyleLogic();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DesktopPlayerStyle value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DesktopPlayerStyle>(value),
    );
  }
}

String _$desktopPlayerStyleLogicHash() =>
    r'4926660f0f5c694230e375a3b14ef4b3818c9d86';

abstract class _$DesktopPlayerStyleLogic extends $Notifier<DesktopPlayerStyle> {
  DesktopPlayerStyle build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DesktopPlayerStyle, DesktopPlayerStyle>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DesktopPlayerStyle, DesktopPlayerStyle>,
              DesktopPlayerStyle,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(PlayerStyleLogic)
final playerStyleLogicProvider = PlayerStyleLogicProvider._();

final class PlayerStyleLogicProvider
    extends $NotifierProvider<PlayerStyleLogic, PlayerStyle> {
  PlayerStyleLogicProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerStyleLogicProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerStyleLogicHash();

  @$internal
  @override
  PlayerStyleLogic create() => PlayerStyleLogic();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerStyle value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerStyle>(value),
    );
  }
}

String _$playerStyleLogicHash() => r'd7ef2873697163fd93b3c1c3077e4d4064df34da';

abstract class _$PlayerStyleLogic extends $Notifier<PlayerStyle> {
  PlayerStyle build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlayerStyle, PlayerStyle>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlayerStyle, PlayerStyle>,
              PlayerStyle,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

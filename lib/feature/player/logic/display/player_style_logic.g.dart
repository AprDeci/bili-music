// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_style_logic.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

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

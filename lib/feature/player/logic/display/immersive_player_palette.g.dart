// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'immersive_player_palette.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(immersivePlayerPalette)
final immersivePlayerPaletteProvider = ImmersivePlayerPaletteFamily._();

final class ImmersivePlayerPaletteProvider
    extends
        $FunctionalProvider<
          AsyncValue<ImmersivePlayerPalette>,
          ImmersivePlayerPalette,
          FutureOr<ImmersivePlayerPalette>
        >
    with
        $FutureModifier<ImmersivePlayerPalette>,
        $FutureProvider<ImmersivePlayerPalette> {
  ImmersivePlayerPaletteProvider._({
    required ImmersivePlayerPaletteFamily super.from,
    required (String, double) super.argument,
  }) : super(
         retry: null,
         name: r'immersivePlayerPaletteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$immersivePlayerPaletteHash();

  @override
  String toString() {
    return r'immersivePlayerPaletteProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<ImmersivePlayerPalette> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ImmersivePlayerPalette> create(Ref ref) {
    final argument = this.argument as (String, double);
    return immersivePlayerPalette(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is ImmersivePlayerPaletteProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$immersivePlayerPaletteHash() =>
    r'774ce472c79871b8c144ea8362282632eccba0b8';

final class ImmersivePlayerPaletteFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<ImmersivePlayerPalette>,
          (String, double)
        > {
  ImmersivePlayerPaletteFamily._()
    : super(
        retry: null,
        name: r'immersivePlayerPaletteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ImmersivePlayerPaletteProvider call(String coverUrl, double aspectRatio) =>
      ImmersivePlayerPaletteProvider._(
        argument: (coverUrl, aspectRatio),
        from: this,
      );

  @override
  String toString() => r'immersivePlayerPaletteProvider';
}

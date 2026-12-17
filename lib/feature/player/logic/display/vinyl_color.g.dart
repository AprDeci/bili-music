// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vinyl_color.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(vinylColor)
final vinylColorProvider = VinylColorFamily._();

final class VinylColorProvider
    extends $FunctionalProvider<AsyncValue<Color?>, Color?, FutureOr<Color?>>
    with $FutureModifier<Color?>, $FutureProvider<Color?> {
  VinylColorProvider._({
    required VinylColorFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'vinylColorProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vinylColorHash();

  @override
  String toString() {
    return r'vinylColorProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Color?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Color?> create(Ref ref) {
    final argument = this.argument as String;
    return vinylColor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VinylColorProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vinylColorHash() => r'4a329e297963ec412b79664817ccfaf5a368537a';

final class VinylColorFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Color?>, String> {
  VinylColorFamily._()
    : super(
        retry: null,
        name: r'vinylColorProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  VinylColorProvider call(String coverUrl) =>
      VinylColorProvider._(argument: coverUrl, from: this);

  @override
  String toString() => r'vinylColorProvider';
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fm_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(fmRepository)
final fmRepositoryProvider = FmRepositoryProvider._();

final class FmRepositoryProvider
    extends $FunctionalProvider<FmRepository, FmRepository, FmRepository>
    with $Provider<FmRepository> {
  FmRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fmRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fmRepositoryHash();

  @$internal
  @override
  $ProviderElement<FmRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FmRepository create(Ref ref) {
    return fmRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FmRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FmRepository>(value),
    );
  }
}

String _$fmRepositoryHash() => r'a9e4d0580a49827f5b2df6eb196d05cb4a14bac0';

@ProviderFor(FmController)
final fmControllerProvider = FmControllerProvider._();

final class FmControllerProvider
    extends $NotifierProvider<FmController, FmState> {
  FmControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fmControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fmControllerHash();

  @$internal
  @override
  FmController create() => FmController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FmState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FmState>(value),
    );
  }
}

String _$fmControllerHash() => r'0078909834e93924b7147ce6cfe3f56d35621420';

abstract class _$FmController extends $Notifier<FmState> {
  FmState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FmState, FmState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FmState, FmState>,
              FmState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

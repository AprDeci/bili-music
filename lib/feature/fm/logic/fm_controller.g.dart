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

@ProviderFor(fmPreviewCover)
final fmPreviewCoverProvider = FmPreviewCoverFamily._();

final class FmPreviewCoverProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  FmPreviewCoverProvider._({
    required FmPreviewCoverFamily super.from,
    required PlayableItem super.argument,
  }) : super(
         retry: null,
         name: r'fmPreviewCoverProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$fmPreviewCoverHash();

  @override
  String toString() {
    return r'fmPreviewCoverProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    final argument = this.argument as PlayableItem;
    return fmPreviewCover(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FmPreviewCoverProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$fmPreviewCoverHash() => r'cff9828b68b593cc5feb58237f12cbc68929ba54';

final class FmPreviewCoverFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String?>, PlayableItem> {
  FmPreviewCoverFamily._()
    : super(
        retry: null,
        name: r'fmPreviewCoverProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FmPreviewCoverProvider call(PlayableItem track) =>
      FmPreviewCoverProvider._(argument: track, from: this);

  @override
  String toString() => r'fmPreviewCoverProvider';
}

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

String _$fmControllerHash() => r'583267181bea1cd3bf4242ebbf64729da64445b1';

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

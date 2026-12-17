// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'updater_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(updateRepository)
final updateRepositoryProvider = UpdateRepositoryProvider._();

final class UpdateRepositoryProvider
    extends
        $FunctionalProvider<
          UpdateRepository,
          UpdateRepository,
          UpdateRepository
        >
    with $Provider<UpdateRepository> {
  UpdateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updateRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updateRepositoryHash();

  @$internal
  @override
  $ProviderElement<UpdateRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UpdateRepository create(Ref ref) {
    return updateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdateRepository>(value),
    );
  }
}

String _$updateRepositoryHash() => r'05b71cb2350adba654aaa331de6db3af4e82d6f4';

@ProviderFor(windowsUpdateService)
final windowsUpdateServiceProvider = WindowsUpdateServiceProvider._();

final class WindowsUpdateServiceProvider
    extends
        $FunctionalProvider<
          WindowsUpdateService,
          WindowsUpdateService,
          WindowsUpdateService
        >
    with $Provider<WindowsUpdateService> {
  WindowsUpdateServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowsUpdateServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowsUpdateServiceHash();

  @$internal
  @override
  $ProviderElement<WindowsUpdateService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WindowsUpdateService create(Ref ref) {
    return windowsUpdateService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WindowsUpdateService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WindowsUpdateService>(value),
    );
  }
}

String _$windowsUpdateServiceHash() =>
    r'a730b0ab8d58a30a2a4bd1eb6b71dfdb9193cc57';

@ProviderFor(UpdaterController)
final updaterControllerProvider = UpdaterControllerProvider._();

final class UpdaterControllerProvider
    extends $NotifierProvider<UpdaterController, UpdaterState> {
  UpdaterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updaterControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updaterControllerHash();

  @$internal
  @override
  UpdaterController create() => UpdaterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdaterState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdaterState>(value),
    );
  }
}

String _$updaterControllerHash() => r'd42a00811830d1cbacd8a9dc67a27c1771c80cb5';

abstract class _$UpdaterController extends $Notifier<UpdaterState> {
  UpdaterState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UpdaterState, UpdaterState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UpdaterState, UpdaterState>,
              UpdaterState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(dailyLookup)
final dailyLookupProvider = DailyLookupProvider._();

final class DailyLookupProvider
    extends $FunctionalProvider<DailyLookup, DailyLookup, DailyLookup>
    with $Provider<DailyLookup> {
  DailyLookupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dailyLookupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dailyLookupHash();

  @$internal
  @override
  $ProviderElement<DailyLookup> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DailyLookup create(Ref ref) {
    return dailyLookup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DailyLookup value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DailyLookup>(value),
    );
  }
}

String _$dailyLookupHash() => r'47369948bf1004f3cdb0ea81be9ea88f876d5e32';

@ProviderFor(DailyController)
final dailyControllerProvider = DailyControllerProvider._();

final class DailyControllerProvider
    extends $NotifierProvider<DailyController, DailyState> {
  DailyControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dailyControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dailyControllerHash();

  @$internal
  @override
  DailyController create() => DailyController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DailyState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DailyState>(value),
    );
  }
}

String _$dailyControllerHash() => r'c3d58ee96b01a584c173c6f88aab5db74a959bc1';

abstract class _$DailyController extends $Notifier<DailyState> {
  DailyState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DailyState, DailyState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DailyState, DailyState>,
              DailyState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

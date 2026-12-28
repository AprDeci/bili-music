// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chart_selection.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(ChartSelection)
final chartSelectionProvider = ChartSelectionProvider._();

final class ChartSelectionProvider
    extends $NotifierProvider<ChartSelection, ChartSource> {
  ChartSelectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartSelectionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartSelectionHash();

  @$internal
  @override
  ChartSelection create() => ChartSelection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChartSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChartSource>(value),
    );
  }
}

String _$chartSelectionHash() => r'ac41d6c3784bdba445c6ab69c40a9ce97e45ecd8';

abstract class _$ChartSelection extends $Notifier<ChartSource> {
  ChartSource build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ChartSource, ChartSource>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ChartSource, ChartSource>,
              ChartSource,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(ChartMatches)
final chartMatchesProvider = ChartMatchesProvider._();

final class ChartMatchesProvider
    extends $NotifierProvider<ChartMatches, String?> {
  ChartMatchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartMatchesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartMatchesHash();

  @$internal
  @override
  ChartMatches create() => ChartMatches();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$chartMatchesHash() => r'ddfc57c062a06bd9fb68c74490359823e78e101d';

abstract class _$ChartMatches extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

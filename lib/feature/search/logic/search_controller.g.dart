// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(biliSearchRepository)
final biliSearchRepositoryProvider = BiliSearchRepositoryProvider._();

final class BiliSearchRepositoryProvider
    extends
        $FunctionalProvider<
          BiliSearchRepository,
          BiliSearchRepository,
          BiliSearchRepository
        >
    with $Provider<BiliSearchRepository> {
  BiliSearchRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliSearchRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliSearchRepositoryHash();

  @$internal
  @override
  $ProviderElement<BiliSearchRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BiliSearchRepository create(Ref ref) {
    return biliSearchRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiliSearchRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiliSearchRepository>(value),
    );
  }
}

String _$biliSearchRepositoryHash() =>
    r'9b63a831e13b9292e076221a455613f5a2d39f71';

@ProviderFor(SearchPageController)
final searchPageControllerProvider = SearchPageControllerProvider._();

final class SearchPageControllerProvider
    extends $NotifierProvider<SearchPageController, SearchState> {
  SearchPageControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchPageControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchPageControllerHash();

  @$internal
  @override
  SearchPageController create() => SearchPageController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchState>(value),
    );
  }
}

String _$searchPageControllerHash() =>
    r'8983725c34cc9ff8979bdfa021774d2d268313a6';

abstract class _$SearchPageController extends $Notifier<SearchState> {
  SearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SearchState, SearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SearchState, SearchState>,
              SearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

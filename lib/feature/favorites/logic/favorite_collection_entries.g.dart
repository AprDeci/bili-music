// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorite_collection_entries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(favoriteCollectionDetail)
final favoriteCollectionDetailProvider = FavoriteCollectionDetailFamily._();

final class FavoriteCollectionDetailProvider
    extends
        $FunctionalProvider<
          FavoriteCollection?,
          FavoriteCollection?,
          FavoriteCollection?
        >
    with $Provider<FavoriteCollection?> {
  FavoriteCollectionDetailProvider._({
    required FavoriteCollectionDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'favoriteCollectionDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$favoriteCollectionDetailHash();

  @override
  String toString() {
    return r'favoriteCollectionDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<FavoriteCollection?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FavoriteCollection? create(Ref ref) {
    final argument = this.argument as String;
    return favoriteCollectionDetail(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FavoriteCollection? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FavoriteCollection?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FavoriteCollectionDetailProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$favoriteCollectionDetailHash() =>
    r'b61bd91ee0eed2985d342a490298e29b899fbc64';

final class FavoriteCollectionDetailFamily extends $Family
    with $FunctionalFamilyOverride<FavoriteCollection?, String> {
  FavoriteCollectionDetailFamily._()
    : super(
        retry: null,
        name: r'favoriteCollectionDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FavoriteCollectionDetailProvider call(String collectionId) =>
      FavoriteCollectionDetailProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'favoriteCollectionDetailProvider';
}

@ProviderFor(favoriteCollectionEntries)
final favoriteCollectionEntriesProvider = FavoriteCollectionEntriesFamily._();

final class FavoriteCollectionEntriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FavoriteEntry>>,
          List<FavoriteEntry>,
          FutureOr<List<FavoriteEntry>>
        >
    with
        $FutureModifier<List<FavoriteEntry>>,
        $FutureProvider<List<FavoriteEntry>> {
  FavoriteCollectionEntriesProvider._({
    required FavoriteCollectionEntriesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'favoriteCollectionEntriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$favoriteCollectionEntriesHash();

  @override
  String toString() {
    return r'favoriteCollectionEntriesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<FavoriteEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FavoriteEntry>> create(Ref ref) {
    final argument = this.argument as String;
    return favoriteCollectionEntries(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FavoriteCollectionEntriesProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$favoriteCollectionEntriesHash() =>
    r'182a10c6de92e0a6df2d68318424d21173d60e3b';

final class FavoriteCollectionEntriesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<FavoriteEntry>>, String> {
  FavoriteCollectionEntriesFamily._()
    : super(
        retry: null,
        name: r'favoriteCollectionEntriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FavoriteCollectionEntriesProvider call(String collectionId) =>
      FavoriteCollectionEntriesProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'favoriteCollectionEntriesProvider';
}

@ProviderFor(CollectionSort)
final collectionSortProvider = CollectionSortFamily._();

final class CollectionSortProvider
    extends $NotifierProvider<CollectionSort, FavoriteSort> {
  CollectionSortProvider._({
    required CollectionSortFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'collectionSortProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$collectionSortHash();

  @override
  String toString() {
    return r'collectionSortProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CollectionSort create() => CollectionSort();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FavoriteSort value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FavoriteSort>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CollectionSortProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$collectionSortHash() => r'c6e9d280310a20afeac7879b3af89c7e074e8e3d';

final class CollectionSortFamily extends $Family
    with
        $ClassFamilyOverride<
          CollectionSort,
          FavoriteSort,
          FavoriteSort,
          FavoriteSort,
          String
        > {
  CollectionSortFamily._()
    : super(
        retry: null,
        name: r'collectionSortProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CollectionSortProvider call(String collectionId) =>
      CollectionSortProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'collectionSortProvider';
}

abstract class _$CollectionSort extends $Notifier<FavoriteSort> {
  late final _$args = ref.$arg as String;
  String get collectionId => _$args;

  FavoriteSort build(String collectionId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FavoriteSort, FavoriteSort>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FavoriteSort, FavoriteSort>,
              FavoriteSort,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(collectionMetadata)
final collectionMetadataProvider = CollectionMetadataFamily._();

final class CollectionMetadataProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, Metadata>>,
          Map<String, Metadata>,
          FutureOr<Map<String, Metadata>>
        >
    with
        $FutureModifier<Map<String, Metadata>>,
        $FutureProvider<Map<String, Metadata>> {
  CollectionMetadataProvider._({
    required CollectionMetadataFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'collectionMetadataProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$collectionMetadataHash();

  @override
  String toString() {
    return r'collectionMetadataProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Map<String, Metadata>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, Metadata>> create(Ref ref) {
    final argument = this.argument as String;
    return collectionMetadata(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CollectionMetadataProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$collectionMetadataHash() =>
    r'de0c9e8fa57c83c2496f49f26d96323eb5df62c7';

final class CollectionMetadataFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Map<String, Metadata>>, String> {
  CollectionMetadataFamily._()
    : super(
        retry: null,
        name: r'collectionMetadataProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CollectionMetadataProvider call(String collectionId) =>
      CollectionMetadataProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'collectionMetadataProvider';
}

@ProviderFor(sortedCollectionEntries)
final sortedCollectionEntriesProvider = SortedCollectionEntriesFamily._();

final class SortedCollectionEntriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FavoriteEntry>>,
          AsyncValue<List<FavoriteEntry>>,
          AsyncValue<List<FavoriteEntry>>
        >
    with $Provider<AsyncValue<List<FavoriteEntry>>> {
  SortedCollectionEntriesProvider._({
    required SortedCollectionEntriesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'sortedCollectionEntriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sortedCollectionEntriesHash();

  @override
  String toString() {
    return r'sortedCollectionEntriesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<List<FavoriteEntry>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<FavoriteEntry>> create(Ref ref) {
    final argument = this.argument as String;
    return sortedCollectionEntries(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<FavoriteEntry>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<FavoriteEntry>>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SortedCollectionEntriesProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sortedCollectionEntriesHash() =>
    r'8c26d34be52bd6c692a922277f44195844fd476b';

final class SortedCollectionEntriesFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<List<FavoriteEntry>>, String> {
  SortedCollectionEntriesFamily._()
    : super(
        retry: null,
        name: r'sortedCollectionEntriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SortedCollectionEntriesProvider call(String collectionId) =>
      SortedCollectionEntriesProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'sortedCollectionEntriesProvider';
}

@ProviderFor(favoriteCollectionPreviewEntry)
final favoriteCollectionPreviewEntryProvider =
    FavoriteCollectionPreviewEntryFamily._();

final class FavoriteCollectionPreviewEntryProvider
    extends
        $FunctionalProvider<
          AsyncValue<FavoriteEntry?>,
          FavoriteEntry?,
          FutureOr<FavoriteEntry?>
        >
    with $FutureModifier<FavoriteEntry?>, $FutureProvider<FavoriteEntry?> {
  FavoriteCollectionPreviewEntryProvider._({
    required FavoriteCollectionPreviewEntryFamily super.from,
    required (String, {bool requireCover}) super.argument,
  }) : super(
         retry: null,
         name: r'favoriteCollectionPreviewEntryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$favoriteCollectionPreviewEntryHash();

  @override
  String toString() {
    return r'favoriteCollectionPreviewEntryProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<FavoriteEntry?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FavoriteEntry?> create(Ref ref) {
    final argument = this.argument as (String, {bool requireCover});
    return favoriteCollectionPreviewEntry(
      ref,
      argument.$1,
      requireCover: argument.requireCover,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FavoriteCollectionPreviewEntryProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$favoriteCollectionPreviewEntryHash() =>
    r'7c9c0e5e8e4ad665aa9033502f5abf7d5dd137bf';

final class FavoriteCollectionPreviewEntryFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<FavoriteEntry?>,
          (String, {bool requireCover})
        > {
  FavoriteCollectionPreviewEntryFamily._()
    : super(
        retry: null,
        name: r'favoriteCollectionPreviewEntryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FavoriteCollectionPreviewEntryProvider call(
    String collectionId, {
    bool requireCover = false,
  }) => FavoriteCollectionPreviewEntryProvider._(
    argument: (collectionId, requireCover: requireCover),
    from: this,
  );

  @override
  String toString() => r'favoriteCollectionPreviewEntryProvider';
}

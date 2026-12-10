// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorite_collection_entries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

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
    r'4a1ac03e8f730b3c0a11f5ca8a47585c6762714b';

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

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'metadata_backfill_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(MetadataBackfillController)
final metadataBackfillControllerProvider =
    MetadataBackfillControllerProvider._();

final class MetadataBackfillControllerProvider
    extends
        $NotifierProvider<MetadataBackfillController, MetadataBackfillState> {
  MetadataBackfillControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'metadataBackfillControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$metadataBackfillControllerHash();

  @$internal
  @override
  MetadataBackfillController create() => MetadataBackfillController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MetadataBackfillState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MetadataBackfillState>(value),
    );
  }
}

String _$metadataBackfillControllerHash() =>
    r'e6b6e94215aa9bfe139795a745f89795eb47de80';

abstract class _$MetadataBackfillController
    extends $Notifier<MetadataBackfillState> {
  MetadataBackfillState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MetadataBackfillState, MetadataBackfillState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MetadataBackfillState, MetadataBackfillState>,
              MetadataBackfillState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

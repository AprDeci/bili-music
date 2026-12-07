// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bm_client.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(BmClient)
final bmClientProvider = BmClientProvider._();

final class BmClientProvider extends $NotifierProvider<BmClient, Dio> {
  BmClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bmClientProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bmClientHash();

  @$internal
  @override
  BmClient create() => BmClient();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$bmClientHash() => r'6ff29089a61b91d0dee0208fba06a4199fcc7a1f';

abstract class _$BmClient extends $Notifier<Dio> {
  Dio build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Dio, Dio>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Dio, Dio>,
              Dio,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

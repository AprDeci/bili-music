// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'qq_hot_chart.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(qqHotChart)
final qqHotChartProvider = QqHotChartProvider._();

final class QqHotChartProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<QqChartTrack>>,
          List<QqChartTrack>,
          FutureOr<List<QqChartTrack>>
        >
    with
        $FutureModifier<List<QqChartTrack>>,
        $FutureProvider<List<QqChartTrack>> {
  QqHotChartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'qqHotChartProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$qqHotChartHash();

  @$internal
  @override
  $FutureProviderElement<List<QqChartTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<QqChartTrack>> create(Ref ref) {
    return qqHotChart(ref);
  }
}

String _$qqHotChartHash() => r'5311eb36653b822e72b9436741d1fd46ce243748';

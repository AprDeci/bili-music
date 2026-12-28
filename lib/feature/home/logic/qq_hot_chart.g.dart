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
          AsyncValue<List<ChartTrack>>,
          List<ChartTrack>,
          FutureOr<List<ChartTrack>>
        >
    with $FutureModifier<List<ChartTrack>>, $FutureProvider<List<ChartTrack>> {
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
  $FutureProviderElement<List<ChartTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ChartTrack>> create(Ref ref) {
    return qqHotChart(ref);
  }
}

String _$qqHotChartHash() => r'9d1281fe0ace4f6b45ea9e48bc103ad3d23dcc14';

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'netease_hot_chart.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(neteaseHotChart)
final neteaseHotChartProvider = NeteaseHotChartProvider._();

final class NeteaseHotChartProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ChartTrack>>,
          List<ChartTrack>,
          FutureOr<List<ChartTrack>>
        >
    with $FutureModifier<List<ChartTrack>>, $FutureProvider<List<ChartTrack>> {
  NeteaseHotChartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'neteaseHotChartProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$neteaseHotChartHash();

  @$internal
  @override
  $FutureProviderElement<List<ChartTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ChartTrack>> create(Ref ref) {
    return neteaseHotChart(ref);
  }
}

String _$neteaseHotChartHash() => r'1483e0dbf579996ba26182bf5f64bf861c896d14';

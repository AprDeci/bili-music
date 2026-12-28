import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/home/data/netease_hot_chart_repository.dart';
import 'package:bilimusic/feature/home/domain/chart_track.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'netease_hot_chart.g.dart';

@Riverpod(keepAlive: true)
Future<List<ChartTrack>> neteaseHotChart(Ref ref) {
  return NeteaseHotChartRepository(ref.read(biliClientProvider.notifier))
      .fetch();
}

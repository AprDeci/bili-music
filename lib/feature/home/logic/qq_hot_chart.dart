import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/home/data/qq_hot_chart_repository.dart';
import 'package:bilimusic/feature/home/domain/qq_chart_track.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'qq_hot_chart.g.dart';

@Riverpod(keepAlive: true)
Future<List<QqChartTrack>> qqHotChart(Ref ref) {
  return QqHotChartRepository(ref.read(biliClientProvider.notifier)).fetch();
}

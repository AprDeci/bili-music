import 'package:bilimusic/core/hive/hive_keys.dart';
import 'package:bilimusic/core/settings/app_settings_store.dart';
import 'package:bilimusic/feature/player/domain/player_style.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_style_logic.g.dart';

@Riverpod(keepAlive: true)
class PlayerStyleLogic extends _$PlayerStyleLogic {
  @override
  PlayerStyle build() => PlayerStyle.fromId(
    ref
        .watch(appSettingsStoreProvider)
        .readString(HiveKeys.playerStyle, defaultValue: PlayerStyle.classic.id),
  );

  Future<void> setStyle(PlayerStyle style) async {
    await ref
        .read(appSettingsStoreProvider)
        .writeString(HiveKeys.playerStyle, style.id);
    if (ref.mounted) state = style;
  }
}

import 'package:bilimusic/feature/player/domain/player_state.dart';
import 'package:kubai_icons/line.dart';

KubaiLineIcon queueModeIcon(PlayerQueueMode mode, {double size = 22}) {
  final icon = switch (mode) {
    PlayerQueueMode.sequence => KubaiLineIcons.repeat,
    PlayerQueueMode.singleRepeat => KubaiLineIcons.repeat1,
    PlayerQueueMode.shuffle => KubaiLineIcons.shuffle,
  };
  return KubaiLineIcon(icon, size: size, trigger: mode);
}

import 'package:freezed_annotation/freezed_annotation.dart';

part 'updater_state.freezed.dart';

enum UpdatePhase {
  idle,
  probing,
  downloading,
  readyToInstall,
  installing,
  failed,
}

@freezed
abstract class UpdaterState with _$UpdaterState {
  const factory UpdaterState({
    @Default(UpdatePhase.idle) UpdatePhase phase,
    @Default(0) int totalBytes,
    @Default(0) int receivedBytes,
    String? errorMessage,
    String? mirrorHost,
  }) = _UpdaterState;

  const UpdaterState._();

  int get percent =>
      totalBytes <= 0 ? 0 : (receivedBytes * 100 ~/ totalBytes).clamp(0, 100);

  bool get isBusy =>
      phase == UpdatePhase.probing ||
      phase == UpdatePhase.downloading ||
      phase == UpdatePhase.readyToInstall ||
      phase == UpdatePhase.installing;
}

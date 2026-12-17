enum DesktopPlayerStyle { classic, vinyl }

enum PlayerStyle {
  classic('classic'),
  immersiveCover('immersive_cover'),
  vinyl('vinyl');

  const PlayerStyle(this.id);

  final String id;

  static PlayerStyle fromId(String id) => values.firstWhere(
    (PlayerStyle style) => style.id == id,
    orElse: () => classic,
  );
}

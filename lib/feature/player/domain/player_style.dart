enum PlayerStyle {
  classic('classic');

  const PlayerStyle(this.id);

  final String id;

  static PlayerStyle fromId(String id) => values.firstWhere(
    (PlayerStyle style) => style.id == id,
    orElse: () => classic,
  );
}

enum PlayerAssets {
  classicPreview('assets/player/previews/classic.webp'),
  immersiveCoverPreview('assets/player/previews/immersive_cover.webp'),
  vinylPreview('assets/player/previews/vinyl.webp'),
  desktopClassicPreview('assets/player/previews/desktop_classic.webp'),
  desktopVinylPreview('assets/player/previews/desktop_vinyl.webp'),
  vinylTexture('assets/player/textures/vinyl.webp'),
  crystalVinylTexture('assets/player/textures/crystal_vinyl.webp');

  const PlayerAssets(this.path);

  final String path;
}

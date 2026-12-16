const int _neteaseArtworkSize = 1200;
const int _tencentArtworkSize = 800;

final RegExp _neteaseArtworkHost = RegExp(r'^p\d+\.music\.126\.net$');
final RegExp _neteaseSize = RegExp(r'^(\d+)y(\d+)$');
final RegExp _tencentSize = RegExp(
  r'^(/music/photo_new/T002R)(\d+)x(\d+)(M000[A-Za-z0-9]+\.jpg)$',
);

String resolveImmersiveArtworkUrl(String coverUrl) {
  final Uri? uri = Uri.tryParse(coverUrl);
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
    return coverUrl;
  }

  if (_neteaseArtworkHost.hasMatch(uri.host)) {
    final List<String>? params = uri.queryParametersAll['param'];
    if (params == null || params.length != 1) return coverUrl;
    final RegExpMatch? size = _neteaseSize.firstMatch(params.single);
    if (size != null && _canUpgrade(size[1]!, size[2]!, _neteaseArtworkSize)) {
      return uri
          .replace(
            queryParameters: <String, List<String>>{
              ...uri.queryParametersAll,
              'param': ['${_neteaseArtworkSize}y$_neteaseArtworkSize'],
            },
          )
          .toString();
    }
  } else if (uri.host == 'y.gtimg.cn' || uri.host == 'y.qq.com') {
    final RegExpMatch? size = _tencentSize.firstMatch(uri.path);
    if (size != null && _canUpgrade(size[2]!, size[3]!, _tencentArtworkSize)) {
      return uri
          .replace(
            path:
                '${size[1]}${_tencentArtworkSize}x$_tencentArtworkSize${size[4]}',
          )
          .toString();
    }
  }

  return coverUrl;
}

bool _canUpgrade(String width, String height, int target) {
  final int? w = int.tryParse(width);
  final int? h = int.tryParse(height);
  return w != null && h != null && w > 0 && h > 0 && w < target && h < target;
}

import 'dart:io';
import 'dart:ui' as ui;

import 'package:bilimusic/common/util/toast_util.dart';
import 'package:bilimusic/core/cache/cache_util.dart';
import 'package:bilimusic/core/layout/app_layout.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:bilimusic/feature/player/domain/player_display_info.dart';
import 'package:bilimusic/feature/player/domain/player_share.dart';
import 'package:bilimusic/feature/player/logic/utils/player_ui_helpers.dart';
import 'package:bilimusic/feature/player/ui/components/player_share_poster.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showPlayerShareSheet(
  BuildContext context,
  PlayableItem item,
  Duration position,
  PlayerDisplayInfo display,
) async {
  if (!item.hasIdentity) {
    ToastUtil.show('没有可分享的视频链接');
    return;
  }
  final Widget panel = _SharePanel(share: PlayerShare(item, position, display));
  if (AppLayout.isDesktopPlatform) {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(child: SizedBox(width: 440, child: panel)),
    );
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => SafeArea(top: false, child: panel),
  );
}

enum _Action {
  link('复制链接', HugeIcon(icon: HugeIcons.strokeRoundedLink01)),
  poster('图片分享', HugeIcon(icon: HugeIcons.strokeRoundedImage01)),
  system('系统分享', HugeIcon(icon: HugeIcons.strokeRoundedShare02)),
  open('外部应用打开', HugeIcon(icon: HugeIcons.strokeRoundedLinkSquare02)),
  copy('复制图片', HugeIcon(icon: HugeIcons.strokeRoundedCopy01)),
  save('保存图片', HugeIcon(icon: HugeIcons.strokeRoundedDownload04));

  const _Action(this.label, this.icon);
  final String label;
  final HugeIcon icon;
}

class _SharePanel extends StatefulWidget {
  const _SharePanel({required this.share});
  final PlayerShare share;

  @override
  State<_SharePanel> createState() => _SharePanelState();
}

class _SharePanelState extends State<_SharePanel> {
  final GlobalKey _posterKey = GlobalKey();
  bool _preview = false;
  bool _busy = false;
  ImageProvider? _cover;
  PlayerShare get share => widget.share;

  Future<Uint8List> _capture() async {
    await WidgetsBinding.instance.endOfFrame;
    final RenderRepaintBoundary boundary =
        _posterKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    try {
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<bool> _openExternal() async {
    if (!AppLayout.isDesktopPlatform) {
      final Uri appLink = Uri(
        scheme: 'bilibili',
        host: 'video',
        path: '/${share.videoId}',
        queryParameters: share.link.queryParameters,
      );
      try {
        if (await launchUrl(appLink, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } on PlatformException {
        return launchUrl(share.link, mode: LaunchMode.externalApplication);
      }
    }
    return launchUrl(share.link, mode: LaunchMode.externalApplication);
  }

  Future<void> _run(_Action action, BuildContext anchor) async {
    if (_busy) return;
    if (action == _Action.poster) {
      setState(() => _preview = true);
      if (share.cover.isNotEmpty && _cover == null) {
        setState(() => _busy = true);
        final ImageProvider provider = CachedNetworkImageProvider(
          share.cover,
          cacheManager: CacheUtil.imageCacheManager,
        );
        bool failed = false;
        await precacheImage(
          provider,
          context,
          onError: (_, _) => failed = true,
        );
        if (!mounted) return;
        setState(() {
          if (!failed) _cover = provider;
          _busy = false;
        });
      }
      return;
    }
    final RenderBox box = anchor.findRenderObject()! as RenderBox;
    final Rect origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final String name =
          'BiliMusic_${DateTime.now().millisecondsSinceEpoch}.png';
      switch (action) {
        case _Action.link:
          await Clipboard.setData(ClipboardData(text: share.link.toString()));
          ToastUtil.show('链接已复制');
          if (mounted) Navigator.pop(context);
        case _Action.system:
          final Uint8List? bytes = _preview ? await _capture() : null;
          if (!mounted) return;
          await SharePlus.instance.share(
            ShareParams(
              sharePositionOrigin: origin,
              text: bytes == null ? share.systemText : null,
              files: bytes == null
                  ? null
                  : [XFile.fromData(bytes, mimeType: 'image/png')],
              fileNameOverrides: bytes == null ? null : [name],
            ),
          );
        case _Action.open:
          if (!await _openExternal()) {
            ToastUtil.show('无法打开，请尝试复制链接');
          } else if (mounted) {
            Navigator.pop(context);
          }
        case _Action.copy:
          await Pasteboard.writeImage(await _capture());
          ToastUtil.show('图片已复制');
        case _Action.save:
          final Uint8List bytes = await _capture();
          if (!mounted) return;
          if (AppLayout.isDesktopPlatform) {
            final Uri? file = await FilePicker.saveFile(
              dialogTitle: '保存分享图片',
              fileName: name,
              bytes: bytes,
              mimeType: 'image/png',
            );
            if (file == null) return;
          } else {
            final SaveResult result = await SaverGallery.saveImage(
              bytes,
              fileName: name,
              skipIfExists: false,
              albumPath: Platform.isAndroid ? 'Pictures/Bilimusic' : null,
            );
            if (!result.isSuccess) {
              ToastUtil.show('保存失败，请检查相册权限');
              return;
            }
          }
          ToastUtil.show('图片已保存');
        case _Action.poster:
          break;
      }
    } on Object {
      if (mounted) ToastUtil.show('${action.label}失败，请重试');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final List<_Action> actions = _preview
        ? [
            if (!Platform.isLinux) _Action.copy,
            _Action.save,
            if (!Platform.isLinux) _Action.system,
          ]
        : [_Action.link, _Action.poster, _Action.system, _Action.open];
    return PopScope(
      canPop: !_preview,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_busy) setState(() => _preview = false);
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          8,
          AppLayout.isDesktopPlatform ? 12 : 0,
          8,
          22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (_preview)
                  IconButton(
                    tooltip: '返回',
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedArrowLeft01,
                    ),
                    onPressed: _busy
                        ? null
                        : () => setState(() => _preview = false),
                  )
                else
                  const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _preview ? '图片分享' : '分享',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (!_preview)
                  Text(
                    'P${share.page}  ·  ${formatPlayerDuration(share.position)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.pop(context),
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedCancel01,
                    size: 20,
                  ),
                ),
              ],
            ),
            if (_preview)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: (MediaQuery.sizeOf(context).height - 280).clamp(
                      200,
                      462,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: RepaintBoundary(
                        key: _posterKey,
                        child: PlayerSharePoster(share: share, cover: _cover),
                      ),
                    ),
                  ),
                ),
              ),
            SizedBox(
              height: 8,
              child: _busy
                  ? const Center(child: LinearProgressIndicator())
                  : null,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final _Action action in actions)
                  Expanded(
                    child: Builder(
                      builder: (anchor) => InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _busy ? null : () => _run(action, anchor),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundColor: colors.primaryContainer,
                                foregroundColor: colors.onPrimaryContainer,
                                child: action.icon,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                action.label,
                                style: theme.textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

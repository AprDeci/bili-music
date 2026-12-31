// 预览组件使用
import 'package:bilimusic/common/components/badged_icon_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:kubai_icons/line.dart';

@Preview(name: 'badge Icon button')
Widget previewBadgeIconButton() {
  return BadgedIconButton(
    onPressed: () {},
    noBadgeIcon: const KubaiLineIcon(
      KubaiLineIcons.play,
      variant: KubaiLineVariant.fill,
    ),
    badgeIcon: const KubaiLineIcon(
      KubaiLineIcons.playCircle,
      variant: KubaiLineVariant.fill,
    ),
    badge: const Text('100'),
  );
}

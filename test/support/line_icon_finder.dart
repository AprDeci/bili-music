import 'package:flutter_test/flutter_test.dart';
import 'package:kubai_icons/line.dart';

Finder findLineIcon(
  KubaiLineIconData icon, {
  KubaiLineVariant? variant,
  bool skipOffstage = true,
}) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is KubaiLineIcon &&
        widget.icon == icon &&
        (variant == null || widget.variant == variant),
    description: 'KubaiLineIcon(${icon.name}, ${variant?.name ?? 'any'})',
    skipOffstage: skipOffstage,
  );
}

import 'package:bilimusic/feature/player/ui/mobile/player_style_page.dart';
import 'package:flutter/material.dart';

Future<void> openPlayerStylePage(BuildContext context) => Navigator.of(
  context,
).push<void>(MaterialPageRoute<void>(builder: (_) => const PlayerStylePage()));

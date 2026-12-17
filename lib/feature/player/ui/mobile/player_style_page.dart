import 'package:bilimusic/feature/player/domain/player_assets.dart';
import 'package:bilimusic/feature/player/domain/player_style.dart';
import 'package:bilimusic/feature/player/logic/display/player_style_logic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlayerStylePage extends ConsumerStatefulWidget {
  const PlayerStylePage({super.key});

  @override
  ConsumerState<PlayerStylePage> createState() => _PlayerStylePageState();
}

class _PlayerStylePageState extends ConsumerState<PlayerStylePage> {
  bool _saving = false;

  Future<void> _apply(PlayerStyle style) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(playerStyleLogicProvider.notifier).setStyle(style);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('播放器风格保存失败，请重试')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PlayerStyle current = ref.watch(playerStyleLogicProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('播放器风格')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.42,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                for (final PlayerStyle style in PlayerStyle.values)
                  _styleCard(context, style, selected: style == current),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _styleCard(
    BuildContext context,
    PlayerStyle style, {
    required bool selected,
  }) {
    final (label, preview) = switch (style) {
      PlayerStyle.classic => ('经典', PlayerAssets.classicPreview),
      PlayerStyle.vinyl => ('彩胶', PlayerAssets.vinylPreview),
      PlayerStyle.immersiveCover => (
        '沉浸式封面',
        PlayerAssets.immersiveCoverPreview,
      ),
    };
    return Column(
      children: <Widget>[
        Expanded(
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(preview.path, semanticLabel: '$label风格预览'),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        FilledButton.tonal(
          key: ValueKey(style),
          onPressed: selected || _saving ? null : () => _apply(style),
          child: Text(selected ? '使用中' : '使用'),
        ),
      ],
    );
  }
}

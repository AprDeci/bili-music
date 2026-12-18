import 'package:bilimusic/feature/player/domain/player_assets.dart';
import 'package:bilimusic/feature/player/domain/player_style.dart';
import 'package:bilimusic/feature/player/logic/display/player_style_logic.dart';
import 'package:bilimusic/feature/player/ui/components/player_style_check.dart';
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
              childAspectRatio: 0.45,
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
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: ValueKey(style),
        onTap: selected || _saving ? null : () => _apply(style),
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AspectRatio(
                  aspectRatio: 390 / 736,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          preview.path,
                          fit: BoxFit.cover,
                          semanticLabel: '$label风格预览',
                        ),
                      ),
                      if (selected) const PlayerStyleCheck(),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

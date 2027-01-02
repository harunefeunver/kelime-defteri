import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'notebook.dart';
import 'settings.dart';
import 'words.dart';

/// Dinleme, okuma ve konuşma partneri blokları: süre tutar, adımları gösterir.
class BlockTimerScreen extends StatefulWidget {
  const BlockTimerScreen({super.key, required this.block});
  final Block block;
  @override
  State<BlockTimerScreen> createState() => _BlockTimerScreenState();
}

class _BlockTimerScreenState extends State<BlockTimerScreen> {
  late final Timer _tick;
  Block get b => widget.block;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  Skill? get _skill => switch (b.id) {
    BlockId.listen || BlockId.fun => Skill.listen,
    BlockId.read => Skill.read,
    BlockId.output => Skill.speak,
    _ => null,
  };

  Future<void> _finish(DateTime start) async {
    final s = context.storeRead;
    final min = max(1, (s.now().difference(start).inSeconds / 60).round());
    // Unutulup açık kalan sayaç istatistiği bozmasın.
    final saved = min > b.minutes * 3
        ? await showDialog<int>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Sayaç uzun süre açık kalmış'),
              content: Text('${hours(min)} geçmiş. Hangisini kaydedelim?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, min),
                  child: Text(hours(min)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(c, b.minutes),
                  child: Text('${b.minutes} dk'),
                ),
              ],
            ),
          )
        : min;
    if (saved == null) return;
    await s.addMinutes(b.id, saved, talk: b.task == OutputTask.partner);
    await s.stopBlock();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final r = s.running;
    final mine = r?.block == b.id ? r : null;
    final sec = mine == null ? 0 : s.now().difference(mine.start).inSeconds;
    final target = b.minutes * 60;
    final res = _skill == null ? null : s.picked(_skill!);
    final t = context.text;
    final white = t.bodyLarge?.copyWith(color: Chalk.white);
    final color = blockColor(b.id);
    return BoardScaffold(
      title: Text(b.title),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              children: [
                Text(
                  clock(sec),
                  style: t.headlineMedium?.copyWith(
                    color: Chalk.white,
                    fontSize: 76,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text('Hedef ${b.minutes} dakika', style: white),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: min(1, sec / target),
                    minHeight: 12,
                    color: color,
                    backgroundColor: Chalk.white.withValues(alpha: .15),
                  ),
                ),
                const SizedBox(height: 28),
                for (final (i, step) in stepsFor(
                  b,
                  long: s.dailyMinutes >= 120,
                ).indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${i + 1}',
                            style: white?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(child: Text(step, style: white)),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (_skill != null)
                      _action(
                        res == null ? 'Kaynak seç' : '${res.name} aç',
                        () => res == null
                            ? context.push(const ResourcesScreen())
                            : context.open(res.url),
                      ),
                    if (b.id == BlockId.output)
                      _action(
                        'Hata yaz',
                        () => context.sheet(const ErrorSheet()),
                      )
                    else
                      _action(
                        'Kelime ekle',
                        () => context.sheet(const WordSheet()),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: mine == null
                ? ChalkButton(
                    r == null
                        ? 'Süreyi başlat'
                        : 'Diğer bloğu bırak, bunu başlat',
                    color: color,
                    onPressed: () => s.startBlock(b.id),
                  )
                : ChalkButton(
                    'Bitir ve kaydet',
                    color: color,
                    onPressed: () => _finish(mine.start),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _action(String label, VoidCallback f) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      foregroundColor: Chalk.white,
      side: const BorderSide(color: Chalk.white),
    ),
    onPressed: f,
    child: Text(label),
  );
}

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';

typedef Question = ({Word word, List<String> options});

const perLevel = 5;
const passMark = 4;

/// Her seviyeden [perLevel] soru; yanlış şıklar aynı seviyeden gelir.
Map<String, List<Question>> buildPlacement(List<Word> deck, Random rnd) => {
  for (final l in levels)
    l: () {
      final pool = deck.where((w) => w.level == l).toList()..shuffle(rnd);
      return [
        for (final w in pool.take(perLevel))
          (
            word: w,
            options: [
              w.meaning,
              ...pool
                  .where((o) => o.meaning != w.meaning && o.pos == w.pos)
                  .followedBy(pool.where((o) => o.pos != w.pos))
                  .map((o) => o.meaning)
                  .toSet()
                  .where((m) => m != w.meaning)
                  .take(3),
            ]..shuffle(rnd),
          ),
      ];
    }(),
};

/// Geçilen seviye sayısından aşama: hiç geçilmediyse sıfırdan başlanır.
int stageForPassed(int passed) => min(passed, stages.length - 1);

/// Kelime bilgisine dayalı kısa test. Seçilen aşamayı döndürür.
class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});
  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  late final Map<String, List<Question>> _all;
  var _level = 0;
  var _i = 0;
  var _right = 0;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _all = buildPlacement(context.storeRead.builtin, Random());
  }

  void _answer(String? option) => setState(() {
    final qs = _all[levels[_level]]!;
    if (option == qs[_i].word.meaning) _right++;
    _i++;
    if (_i < qs.length) return;
    final passed = _right >= passMark;
    if (passed) _level++;
    _i = 0;
    _right = 0;
    _done = !passed || _level == stages.length - 1;
  });

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final white = t.bodyLarge?.copyWith(color: Chalk.white);
    if (_done) {
      final stage = stageForPassed(_level);
      return BoardScaffold(
        title: const Text('Sonuç'),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Text(
                'Sana uygun aşama ${stages[stage].name}',
                style: t.headlineMedium?.copyWith(color: Chalk.white),
              ),
              const SizedBox(height: 10),
              Text(
                'Bu kısa test yalnızca kelime bilgine bakar. Aşamanı ayarlardan istediğin zaman değiştirebilirsin.',
                style: white,
              ),
              const Spacer(flex: 2),
              ChalkButton(
                'Bu aşamayı seç',
                onPressed: () => Navigator.pop(context, stage),
              ),
            ],
          ),
        ),
      );
    }
    final q = _all[levels[_level]]![_i];
    return BoardScaffold(
      title: Text('${levels[_level]}, soru ${_i + 1} / $perLevel'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        children: [
          SentenceText(
            q.word,
            size: 27,
            color: Chalk.white,
            accent: Chalk.yellow,
          ),
          const SizedBox(height: 24),
          for (final o in q.options) ...[
            ChalkButton(o, color: Chalk.mint, onPressed: () => _answer(o)),
            const SizedBox(height: 10),
          ],
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Chalk.white),
            onPressed: () => _answer(null),
            child: const Text('Bilmiyorum'),
          ),
        ],
      ),
    );
  }
}

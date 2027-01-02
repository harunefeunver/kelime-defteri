import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../core/services.dart';
import '../core/srs.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'words.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final AppStore s;
  final _input = TextEditingController();
  CardState? _card;
  var _revealed = false;
  var _typing = false;
  var _count = 0;
  var _correct = 0;
  var _busy = false;
  var _seconds = 0;
  var _savedMinutes = 0;
  DateTime _shownAt = DateTime.now();
  (CardState, DayLog, bool)? _last;

  Word get _word => s.words[_card!.id]!;

  @override
  void initState() {
    super.initState();
    s = context.storeRead;
    _next();
  }

  @override
  void dispose() {
    _input.dispose();
    Speech.stop();
    super.dispose();
  }

  void _show(CardState? c) {
    _card = c;
    _revealed = false;
    _input.clear();
    _shownAt = DateTime.now();
    // Oturan kelimelerde tanımak yetmez: anlamdan kelimeyi üretmen istenir.
    _typing =
        c != null &&
        s.typeMature &&
        !c.learning &&
        c.interval >= 7 &&
        s.words[c.id]!.sentence.contains('*');
  }

  void _next() {
    _show(s.nextCard(avoid: _card?.id));
    if (_card == null) unawaited(_saveTime(done: true));
  }

  Future<void> _saveTime({bool done = false}) async {
    final min = (_seconds / 60).round() - _savedMinutes;
    _savedMinutes += max(0, min);
    if (min > 0 || (done && _count > 0)) {
      await s.addMinutes(BlockId.vocab, max(0, min), done: done);
    }
  }

  void _reveal() {
    FocusScope.of(context).unfocus();
    setState(() => _revealed = true);
    if (s.autoSpeak) _say();
  }

  void _say({bool slow = false}) => Speech.say(
    _word.sentence.isEmpty ? _word.text : _word.plain,
    s.accent,
    slow: slow,
  );

  bool get _typedRight {
    String n(String v) => v.trim().toLowerCase().replaceAll('’', "'");
    final t = n(_input.text);
    return t == n(_word.parts.$2) || t == n(_word.text);
  }

  Future<void> _rate(Rating r) async {
    if (_busy) return;
    _busy = true;
    HapticFeedback.selectionClick();
    Speech.stop();
    final c = _card!;
    _last = (c, DayLog(s.today.toJson()), r != Rating.again);
    // Masada unutulan telefon süreyi şişirmesin: kart başına en çok 60 saniye.
    _seconds += min(60, DateTime.now().difference(_shownAt).inSeconds);
    await s.answer(c, r);
    _count++;
    if (r != Rating.again) _correct++;
    _busy = false;
    if (mounted) setState(_next);
  }

  Future<void> _undo() async {
    final (c, d, ok) = _last!;
    _last = null;
    // Kaydedilmiş dakikalar geri alınmaz, yalnızca cevap geri alınır.
    final day = DayLog({...d.toJson(), 'min': s.today.minutes});
    await s.undo(c, day);
    _count--;
    if (ok) _correct--;
    if (mounted) setState(() => _show(c));
  }

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) unawaited(_saveTime());
    },
    child: BoardScaffold(
      title: _card == null ? null : Text('${max(1, s.left)} kart kaldı'),
      actions: [
        if (_last != null)
          IconButton(
            tooltip: 'Son cevabı geri al',
            icon: const Icon(Icons.undo),
            onPressed: _undo,
          ),
        if (_card != null)
          IconButton(
            tooltip: 'Kelime ayrıntısı',
            icon: const Icon(Icons.more_horiz),
            onPressed: () async {
              setState(() => _revealed = true);
              await context.sheet(WordDetail(_word.id));
              if (!mounted) return;
              // Kelime silinmiş ya da "biliyorum" denmiş olabilir.
              final id = _card!.id;
              if (!s.words.containsKey(id) || s.isKnown(id)) setState(_next);
            },
          ),
      ],
      body: _card == null ? _done(context) : _study(context),
    ),
  );

  Widget _study(BuildContext context) {
    final w = _word, c = _card!;
    final t = context.text;
    final isNew = c.reps == 0;
    final answer = _revealed;
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: answer || _typing ? null : _reveal,
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isNew && !answer)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            'Yeni kelime, ${w.custom ? 'senin eklediğin' : w.level}',
                            style: t.bodyMedium?.copyWith(color: Chalk.mint),
                          ),
                        ),
                      if (_typing && !answer) ...[
                        Text(
                          w.meaning,
                          style: t.titleLarge?.copyWith(color: Chalk.yellow),
                        ),
                        const SizedBox(height: 14),
                      ],
                      SentenceText(
                        w,
                        size: w.sentence.isEmpty ? 38 : 29,
                        color: Chalk.white,
                        accent: Chalk.yellow,
                        blank: _typing && !answer,
                      ),
                      if (_typing && !answer) ...[
                        const SizedBox(height: 20),
                        TextField(
                          controller: _input,
                          autofocus: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          textCapitalization: TextCapitalization.none,
                          style: reading(20, color: Chalk.ink),
                          decoration: InputDecoration(
                            fillColor: Chalk.white,
                            hintText: 'Eksik kelimeyi yaz',
                            hintStyle: t.bodyMedium?.copyWith(
                              color: Palette.light.muted,
                            ),
                          ),
                          onSubmitted: (_) => _reveal(),
                        ),
                      ],
                      if (answer) ..._answer(context, w),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (answer)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: SpacingLine(
              card: c,
              now: s.now(),
              color: Chalk.white,
              accent: Chalk.yellow,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: answer
              ? _ratings(context, c)
              : Column(
                  children: [
                    ChalkButton(
                      _typing ? 'Kontrol et' : 'Cevabı göster',
                      onPressed: _reveal,
                    ),
                    if (isNew)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Chalk.white,
                        ),
                        onPressed: () async {
                          await s.markKnown(w.id, true);
                          if (mounted) setState(_next);
                        },
                        child: const Text('Bunu zaten biliyorum'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  List<Widget> _answer(BuildContext context, Word w) {
    final t = context.text;
    return [
      const SizedBox(height: 22),
      if (_typing) ...[
        Text(
          _typedRight
              ? 'Doğru yazdın.'
              : _input.text.trim().isEmpty
              ? 'Doğrusu: ${w.parts.$2}'
              : 'Sen “${_input.text.trim()}” yazdın, doğrusu: ${w.parts.$2}',
          style: t.bodyLarge?.copyWith(
            color: _typedRight ? Chalk.mint : Chalk.pink,
          ),
        ),
        const SizedBox(height: 10),
      ],
      Text(w.meaning, style: t.headlineSmall?.copyWith(color: Chalk.yellow)),
      const SizedBox(height: 8),
      Row(
        children: [
          Flexible(
            child: Text(
              [w.text, if (w.ipa.isNotEmpty) '/${w.ipa}/'].join('  '),
              style: reading(18, color: Chalk.white),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Cümleyi dinle',
            color: Chalk.white,
            icon: const Icon(Icons.volume_up),
            onPressed: _say,
          ),
          IconButton(
            tooltip: 'Yavaş dinle',
            color: Chalk.white,
            icon: const Icon(Icons.slow_motion_video),
            onPressed: () => _say(slow: true),
          ),
        ],
      ),
    ];
  }

  Widget _ratings(BuildContext context, CardState c) {
    const names = {
      Rating.again: ('Unuttum', Chalk.pink),
      Rating.hard: ('Zor', Chalk.lilac),
      Rating.good: ('İyi', Chalk.mint),
      Rating.easy: ('Kolay', Chalk.blue),
    };
    final now = s.now();
    return Row(
      children: [
        for (final r in Rating.values) ...[
          if (r != Rating.again) const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: names[r]!.$2,
                foregroundColor: Chalk.ink,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 2,
                ),
                minimumSize: const Size(0, 62),
              ),
              onPressed: () => _rate(r),
              child: FittedBox(
                child: Column(
                  children: [
                    Text(names[r]!.$1),
                    const SizedBox(height: 2),
                    Text(
                      Srs.label(c, r, now),
                      style: context.text.labelMedium?.copyWith(
                        color: Chalk.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _done(BuildContext context) {
    final t = context.text;
    final tomorrow = addDays(s.now(), 2);
    final due = s.cards.values
        .where((c) => !c.learning && c.due.isBefore(tomorrow))
        .length;
    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Text(
            _count == 0 ? 'Bugün tekrar edilecek kart yok' : 'Kelimeler tamam',
            style: t.headlineMedium?.copyWith(color: Chalk.white),
          ),
          const SizedBox(height: 10),
          Text(
            [
              if (_count > 0)
                '$_count cevap verdin, $_correct tanesini hatırladın.',
              if (due > 0) 'Yarın $due tekrar var.',
            ].join(' '),
            style: t.bodyLarge?.copyWith(color: Chalk.white),
          ),
          const Spacer(flex: 2),
          ChalkButton('Rutine dön', onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}

import 'package:flutter/services.dart';
import 'package:fsrs/fsrs.dart' show Rating;
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import 'kit.dart';
import 'words.dart';

String shortInterval(Duration d) {
  if (d.inMinutes < 60) return '${d.inMinutes < 1 ? 1 : d.inMinutes} dk';
  if (d.inHours < 24) return '${d.inHours} sa';
  final g = (d.inHours / 24).round();
  if (g < 30) return '$g gün';
  if (g < 365) return '${(g / 30).round()} ay';
  return '${(g / 365).toStringAsFixed(1).replaceAll('.', ',')} yıl';
}

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});
  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  Word? _w;
  bool _open = false, _cloze = false, _started = false;
  DateTime _shown = DateTime.now();
  int _answered = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _next();
    }
  }

  void _next() {
    final s = StoreScope.read(context);
    final w = s.queue().next;
    _w = w;
    _open = false;
    _shown = DateTime.now();
    _cloze = w != null && s.cloze && w.sentence.contains('*') && w.stability >= learnedStability;
  }

  void _say({bool word = false}) {
    final s = StoreScope.read(context);
    Speaker.say(word || _w!.sentence.isEmpty ? _w!.id : _w!.plainSentence, british: s.british);
  }

  void _reveal() {
    setState(() => _open = true);
    if (StoreScope.read(context).autoSpeak) _say();
  }

  void _rate(Rating r) {
    HapticFeedback.selectionClick();
    final sec = DateTime.now().difference(_shown).inSeconds.clamp(1, 60);
    StoreScope.read(context).rate(_w!, r, seconds: sec);
    setState(() {
      _answered++;
      _next();
    });
  }

  void _undo() {
    StoreScope.read(context).undo();
    setState(() {
      if (_answered > 0) _answered--;
      _next();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), q = s.queue();
    final fresh = _w?.status == WordStatus.fresh;
    return Scaffold(
      backgroundColor: k.desk,
      appBar: AppBar(
        backgroundColor: k.desk,
        title: Text(_w == null ? 'Kelime' : '${q.learning.length + q.waiting.length + q.reviews.length} tekrar, ${q.fresh.length} yeni',
            style: const TextStyle(fontFamily: 'Hanken', fontSize: 17, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(tooltip: 'Son cevabı geri al', onPressed: s.canUndo ? _undo : null, icon: const Icon(Icons.undo)),
          if (_w != null)
            IconButton(
              tooltip: 'Kelime ayrıntısı',
              icon: const Icon(Icons.more_horiz),
              onPressed: !_open
                  ? null
                  : () async {
                      await showWord(context, _w!);
                      if (mounted && (s.words[_w!.id] == null || _w!.status == WordStatus.known)) setState(_next);
                    },
            ),
        ],
      ),
      body: SafeArea(child: _w == null ? _finished(s, k) : _card(context, s, k, fresh)),
    );
  }

  Widget _card(BuildContext context, Store s, Notebook k, bool fresh) {
    final w = _w!, t = Theme.of(context).textTheme;
    return Column(children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Material(
            elevation: 1,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(4),
            child: RuledPaper(
              child: InkWell(
                onTap: _open ? null : _reveal,
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight, minWidth: box.maxWidth),
                      child: IntrinsicHeight(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Padding(
                        padding: const EdgeInsets.fromLTRB(gutter + 20, 28, 20, 24),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (fresh) Text('Yeni kelime', style: t.bodyMedium!.copyWith(color: k.green, fontWeight: FontWeight.w700)),
                          if (fresh) const SizedBox(height: 8),
                          SentenceText(w, blank: _cloze && !_open),
                          if (_cloze && !_open) ...[const SizedBox(height: 16), Text(w.meaning, style: t.titleLarge)],
                          const SizedBox(height: 24),
                          if (!_open)
                            Text(_cloze ? 'Boşluğa hangi kelime gelir?' : 'Altı çizili kelime ne demek?', style: t.bodyMedium)
                          else ...[
                            Text(w.id, style: TextStyle(fontFamily: 'Andika', fontSize: 30, fontWeight: FontWeight.w700, height: 1.3, color: k.ink)),
                            if (w.ipa.isNotEmpty) Text('/${w.ipa}/', style: TextStyle(fontFamily: 'Andika', fontSize: 18, color: k.pencil)),
                            const SizedBox(height: 8),
                            Text(w.meaning, style: t.titleLarge!.copyWith(color: k.blue, fontSize: 24)),
                            const SizedBox(height: 16),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              OutlinedButton.icon(
                                  onPressed: () => _say(word: true), icon: const Icon(Icons.volume_up_outlined), label: const Text('Kelime')),
                              if (w.sentence.isNotEmpty)
                                OutlinedButton.icon(onPressed: _say, icon: const Icon(Icons.volume_up_outlined), label: const Text('Cümle')),
                            ]),
                          ],
                        ]),
                      ), const Expanded(child: RuleFill())])),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: !_open
            ? Row(children: [
                if (fresh) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        s.markKnown(w, true);
                        setState(_next);
                      },
                      child: const Text('Biliyorum, geç', textAlign: TextAlign.center),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(child: FilledButton(onPressed: _reveal, child: const Text('Cevabı göster', textAlign: TextAlign.center))),
              ])
            : Row(children: [
                for (final (r, label, color) in [
                  (Rating.again, 'Bilemedim', k.margin), (Rating.hard, 'Zor', k.amber),
                  (Rating.good, 'Bildim', k.green), (Rating.easy, 'Kolay', k.blue),
                ])
                  Expanded(
                    flex: r == Rating.again ? 5 : 4,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Material(
                        color: k.paper,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: color, width: 1.5)),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _rate(r),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                            child: Column(children: [
                              FittedBox(
                                  child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: k.ink))),
                              FittedBox(child: Text(shortInterval(s.preview(w, r)), style: TextStyle(fontSize: 13, color: k.pencil))),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
      ),
    ]);
  }

  Widget _finished(Store s, Notebook k) {
    final t = Theme.of(context).textTheme, pause = s.newPause;
    final rev = s.todayRec['rev'] as int? ?? 0, fresh = s.todayRec['new'] as int? ?? 0;
    return RuledPaper(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(gutter + 20, 40, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bugünün kartları bitti', style: t.titleLarge),
          const SizedBox(height: 12),
          Text('Bugün $rev tekrar yaptın ve $fresh yeni kelime gördün.', style: t.bodyLarge),
          if (pause != NewPause.none) ...[
            const SizedBox(height: 12),
            Text(pauseText(pause), style: t.bodyMedium),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                s.allowNewToday();
                setState(_next);
              },
              child: const Text('Yine de yeni kart aç'),
            ),
          ] else if (s.freshWords.isEmpty) ...[
            const SizedBox(height: 12),
            Text('Destede yeni kelime kalmadı. Kelimeler sekmesinden kendi kelimelerini ekle ya da Ayarlar’dan bir seviye daha aç.', style: t.bodyMedium),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Bugüne dön')),
        ]),
      ),
    );
  }
}

String pauseText(NewPause p) => switch (p) {
      NewPause.missedDay => 'Ara verdiğin için bugün sadece tekrar var. Yeni kartlar yarın açılır.',
      NewPause.sunday => 'Pazar hafif gün: sadece tekrar var.',
      NewPause.backlog => 'Tekrarlar birikti. Azalana kadar yeni kart açılmıyor.',
      NewPause.none => '',
    };

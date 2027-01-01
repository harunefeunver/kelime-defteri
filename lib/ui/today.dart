import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../notify.dart';
import '../plan.dart';
import '../store.dart';
import 'kit.dart';
import 'settings.dart';
import 'study.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.goTo});
  final void Function(int tab) goTo;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), t = Theme.of(context).textTheme;
    final blocks = s.todayBlocks;
    final left = blocks.where((b) => !s.isDone(b.id)).fold(0, (a, b) => a + b.minutes);
    final test = s.daysUntil('efset'), rec = s.daysUntil('record');
    return ListView(padding: EdgeInsets.zero, children: [
      _Cover(s: s),
      if (s.timer != null)
        LineRow(
          mark: Icon(s.timerPaused ? Icons.pause : Icons.timer_outlined, color: k.blue),
          onTap: () => push(context, const TimerScreen()),
          trailing: const Icon(Icons.chevron_right),
          child: TwoLines(s.timer!['title'] as String, s.timerPaused ? 'Sayaç duraklatıldı' : 'Sayaç çalışıyor'),
        ),
      SectionTitle('Bugünün rutini',
          trailing: Text(left == 0 ? 'Bitti' : '$left dk kaldı',
              style: t.titleMedium!.copyWith(color: left == 0 ? k.green : k.pencil))),
      for (final b in blocks)
        LineRow(
          onTap: () => _openBlock(context, s, b),
          mark: IconButton(
            tooltip: s.isDone(b.id) ? '${b.title} yapıldı, işareti kaldır' : '${b.title} yapıldı olarak işaretle',
            onPressed: () => s.toggleDone(b.id),
            icon: Icon(s.isDone(b.id) ? Icons.check : Icons.check_box_outline_blank,
                color: s.isDone(b.id) ? k.green : k.pencil, size: s.isDone(b.id) ? 30 : 24),
          ),
          trailing: Text(s.secondsToday(b.id) >= 60 ? '${s.secondsToday(b.id) ~/ 60}/${b.minutes} dk' : '${b.minutes} dk',
              style: t.bodyMedium),
          child: TwoLines(b.title, b.what, done: s.isDone(b.id)),
        ),
      if (test == null || test <= 0)
        LineRow(
          mark: Icon(Icons.straighten, color: k.margin),
          onTap: () => goTo(3),
          trailing: const Icon(Icons.chevron_right),
          child: TwoLines(test == null ? 'Seviyeni ölç' : 'Seviye testi zamanı', 'EF SET 50 testini çöz, puanını İlerleme’ye yaz'),
        )
      else if (rec == null || rec <= 0)
        LineRow(
          mark: Icon(Icons.mic_none, color: k.margin),
          onTap: () => goTo(3),
          trailing: const Icon(Icons.chevron_right),
          child: const TwoLines('Aylık konuşma kaydı', 'Aynı konuyu 2 dakika anlat, öncekiyle karşılaştır'),
        ),
      const LineRow(rule: false, child: SizedBox(height: 40)),
    ]);
  }

  void _openBlock(BuildContext context, Store s, Block b) {
    if (b.id == 'vocab') {
      push(context, const StudyScreen());
    } else if (b.id == 'check') {
      if (!s.isDone('check')) s.toggleDone('check');
      goTo(3);
    } else {
      push(context, BlockScreen(block: b));
    }
  }
}

/// Mavi defter kabı ve beyaz etiketi.
class _Cover extends StatelessWidget {
  const _Cover({required this.s});
  final Store s;

  @override
  Widget build(BuildContext context) {
    final k = Notebook.of(context), q = s.queue(), pause = s.newPause;
    const ink = Color(0xFF14213D);
    final reviews = q.learning.length + q.waiting.length + q.reviews.length;
    Widget row(String a, String b) => Container(
          padding: const EdgeInsets.only(top: 7, bottom: 2),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF9DB4D8)))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            SizedBox(width: 72, child: Text(a, style: const TextStyle(fontSize: 14, color: Color(0xFF1F4690), fontWeight: FontWeight.w600))),
            Expanded(child: Text(b, style: const TextStyle(fontFamily: 'Andika', fontSize: 18, height: 1.35, color: ink))),
          ]),
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Container(
        color: k.cover,
        padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 8, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('Kelime Defteri', style: TextStyle(color: k.onCover, fontSize: 17, fontWeight: FontWeight.w700))),
            IconButton(
              tooltip: 'Ayarlar', color: k.onCover, onPressed: () => push(context, const SettingsScreen()), icon: const Icon(Icons.settings_outlined)),
          ]),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFF1F4690), width: 1.5), borderRadius: BorderRadius.circular(7)),
              child: Column(children: [
                row('Aşama', s.stage.name),
                row('Tarih', trDate(s.today, day: true)),
                row('Kartlar', q.total == 0 ? 'Bugünlük bitti' : '$reviews tekrar, ${q.fresh.length} yeni'),
              ]),
            ),
          ),
          if (pause != NewPause.none) ...[
            const SizedBox(height: 12),
            Text(pauseText(pause), style: TextStyle(color: k.onCover, fontSize: 15, height: 1.4)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF1F4690), minimumSize: const Size(0, 54)),
            onPressed: () => push(context, const StudyScreen()),
            child: Text(q.total == 0 ? 'Özeti gör' : 'Kartlara başla'),
          ),
        ]),
      ),
    );
  }
}

/// Bir bloğun nasıl yapılacağı, kaynakları ve sayacı.
class BlockScreen extends StatefulWidget {
  const BlockScreen({super.key, required this.block});
  final Block block;
  @override
  State<BlockScreen> createState() => _BlockScreenState();
}

class _BlockScreenState extends State<BlockScreen> {
  int _topic = DateTime.now().day % speakingTopics.length;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), t = Theme.of(context).textTheme, k = Notebook.of(context), b = widget.block;
    final g = guideKey(b.id, s.today.weekday), fluency = g == 'fluency';
    final res = resources.where((r) => r.skills.contains(g)).toList();
    final topError = s.topTopic;
    return Scaffold(
      appBar: AppBar(title: Text(b.title)),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(children: [
              LineRow(child: Text(b.what, style: t.titleMedium)),
              if (fluency || g == 'talk')
                LineRow(
                  trailing: IconButton(
                    tooltip: 'Başka konu', icon: const Icon(Icons.refresh),
                    onPressed: () => setState(() => _topic = (_topic + 1) % speakingTopics.length)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Konu önerisi', style: t.bodyMedium),
                    Text(speakingTopics[_topic], style: TextStyle(fontFamily: 'Andika', fontSize: 20, height: 1.4, color: k.ink)),
                  ]),
                ),
              if (g == 'grammar' && topError != null)
                LineRow(child: TwoLines('Bu haftanın konusu: ${topError.$1}', 'Son iki haftada ${topError.$2} hata yazdın')),
              const SectionTitle('Nasıl yapılır'),
              for (final (i, h) in (howTo[g] ?? const <String>[]).indexed)
                LineRow(mark: Text('${i + 1}', style: t.titleMedium!.copyWith(color: k.pencil)), child: Text(h, style: t.bodyLarge)),
              if (res.isNotEmpty) const SectionTitle('Kaynaklar'),
              for (final r in res) ResourceRow(r),
              const LineRow(rule: false, child: SizedBox(height: 24)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  if (s.timer != null) {
                    final running = s.timer!['block'] == b.id;
                    if (!running && !await confirm(context, 'Çalışan sayaç var', '“${s.timer!['title']}” için geçen süre kaydedilip yeni sayaç başlasın mı?', 'Kaydet ve başlat')) return;
                    if (!running) s.finishTimer(save: true);
                  }
                  if (s.timer == null) {
                    s.startTimer(b.id, fluency ? [240, 180, 120] : [b.minutes * 60], fluency ? '4/3/2' : b.title);
                    unawaited(Notify.timerEnd(s.timerTotal, b.title));
                  }
                  if (context.mounted) await push(context, const TimerScreen());
                },
                child: Text(s.timer?['block'] == b.id ? 'Sayaca dön' : fluency ? '4/3/2 sayacını başlat' : '${b.minutes} dakikayı başlat'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class ResourceRow extends StatelessWidget {
  const ResourceRow(this.r, {super.key});
  final Resource r;
  @override
  Widget build(BuildContext context) => LineRow(
        onTap: () => openUrl(context, r.url),
        mark: Text(r.level, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Notebook.of(context).pencil)),
        trailing: const Icon(Icons.open_in_new, size: 20),
        child: TwoLines(r.name, '${r.what}. ${r.cost}.'),
      );
}

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});
  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  late final Timer _tick;
  int? _phase;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      final s = StoreScope.read(context);
      if (s.timer == null) return;
      final p = _position(s).$1;
      if (_phase != null && p != _phase) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
      setState(() => _phase = p);
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  /// (tur sırası, turda kalan saniye); hepsi bittiyse sıra = tur sayısı.
  (int, int) _position(Store s) {
    final ph = (s.timer!['phases'] as List).cast<int>();
    var e = s.timerElapsed;
    for (var i = 0; i < ph.length; i++) {
      if (e < ph[i]) return (i, ph[i] - e);
      e -= ph[i];
    }
    return (ph.length, 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), t = Theme.of(context).textTheme;
    if (s.timer == null) return const Scaffold();
    final ph = (s.timer!['phases'] as List).cast<int>();
    final (i, left) = _position(s);
    final over = i >= ph.length;
    final time = '${(left ~/ 60).toString().padLeft(2, '0')}:${(left % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: Text(s.timer!['title'] as String)),
      body: SafeArea(
        child: RuledPaper(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(gutter + 20, 32, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                label: over ? 'Süre doldu' : 'Kalan süre $time',
                excludeSemantics: true,
                child: FittedBox(
                  child: Text(over ? 'Bitti' : time,
                      style: TextStyle(
                          fontFamily: 'Andika', fontSize: 88, fontWeight: FontWeight.w700, height: 1.2, color: over ? k.green : k.ink)),
                ),
              ),
              Text(
                over
                    ? 'Süre doldu. Kaydedip rutine dön.'
                    : s.timerPaused
                        ? 'Duraklatıldı'
                        : ph.length > 1
                            ? '${i + 1}. anlatım: aynı konu, ${ph[i] ~/ 60} dakika'
                            : 'Başka uygulamaya geçebilirsin, süre işlemeye devam eder.',
                style: t.bodyLarge,
              ),
              if (ph.length > 1) ...[
                const SizedBox(height: 24),
                for (final (j, p) in ph.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Icon(j < i ? Icons.check : j == i ? Icons.mic : Icons.mic_none, color: j < i ? k.green : j == i ? k.margin : k.pencil),
                      const SizedBox(width: 12),
                      Text('${p ~/ 60} dakika', style: t.titleMedium),
                    ]),
                  ),
              ],
              const Spacer(),
              if (!over) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      s.toggleTimer();
                      Notify.timerEnd(s.timerPaused ? null : s.timerTotal - s.timerElapsed, s.timer!['title'] as String);
                    },
                    child: Text(s.timerPaused ? 'Sürdür' : 'Duraklat'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Notify.timerEnd(null);
                    final sec = s.timerElapsed;
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    s.finishTimer(save: true);
                    toast(context, '${trMinutes(sec)} kaydedildi');
                  },
                  child: const Text('Bitir ve kaydet'),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: () async {
                    if (!await confirm(context, 'Kaydetmeden çık?', 'Geçen süre silinir.', 'Sil')) return;
                    unawaited(Notify.timerEnd(null));
                    if (!context.mounted) return;
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    s.finishTimer(save: false);
                  },
                  child: const Text('Kaydetmeden çık'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

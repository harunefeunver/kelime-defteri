import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../plan.dart';
import '../store.dart';
import 'kit.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), t = Theme.of(context).textTheme, w = s.week();
    final target = weeklyTargetMinutes(s.hours), st = s.stage, goal = st.high - st.low;
    final learned = s.count(WordStatus.learned), learning = s.count(WordStatus.learning), known = s.count(WordStatus.known);
    final weeks = [for (var i = 1; i <= 8; i++) (i, s.week(i))].where((e) => e.$2.seconds > 0 || e.$2.introduced > 0).toList();
    String due(String type) {
      final d = s.daysUntil(type);
      return d == null ? 'Henüz yapılmadı' : d <= 0 ? 'Zamanı geldi' : 'Sıradaki $d gün sonra';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('İlerleme')),
      body: ListView(children: [
        LineRow(
          pad: 18,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Bu hafta ${trMinutes(w.seconds)}', style: t.titleLarge),
            Text('Plandaki hedef ${trMinutes(target * 60)}', style: t.bodyMedium),
            const SizedBox(height: 16),
            _WeekBars(perDay: w.perDay, today: s.today.weekday, hours: s.hours),
          ]),
        ),
        LineRow(
          mark: _num(context, '${w.learned}'),
          child: TwoLines('Öğrenilen kelime', '${w.introduced} yeni kelimeyle tanıştın')),
        LineRow(
          mark: _num(context, '${w.speaking}'),
          child: TwoLines('Konuşma günü', w.speaking >= 2 ? 'Haftalık en az 2 hedefi tamam' : 'Plan: haftada en az 2')),
        SectionTitle('${st.name} kelime hedefi'),
        LineRow(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$learned / $goal kelime öğrenildi', style: t.titleMedium),
            const SizedBox(height: 10),
            Semantics(
              label: '$goal kelimenin $learned tanesi öğrenildi',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: min(1, learned / goal), minHeight: 10, backgroundColor: k.desk, color: k.green)),
            ),
            const SizedBox(height: 10),
            Text('$learning kelime yolda${known > 0 ? ', $known kelimeyi zaten biliyordun' : ''}. '
                'Hatırlama gücü 3 haftayı geçen kelime öğrenilmiş sayılır.', style: t.bodyMedium),
            const SizedBox(height: 6),
            Text('Günde ${s.newPerDay} yeni kartla $goal kelime yaklaşık ${(goal / (s.newPerDay * 26)).ceil()} ay sürer. '
                'Destede sırada ${s.freshWords.length} kelime var; gerisini okurken ve dinlerken sen ekleyeceksin.', style: t.bodyMedium),
          ]),
        ),
        SectionTitle('${st.to} olunca yapabileceklerin'),
        for (final g in st.goals)
          LineRow(
            onTap: () => s.toggleGoal(g),
            mark: Icon(s.checkedGoals.contains(g) ? Icons.check : Icons.check_box_outline_blank,
                color: s.checkedGoals.contains(g) ? k.green : k.pencil, semanticLabel: s.checkedGoals.contains(g) ? 'yapabiliyorum' : 'henüz değil'),
            child: Text(g, style: t.bodyLarge)),
        if (s.stageIndex < stages.length - 1 && st.goals.every(s.checkedGoals.contains))
          LineRow(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () => s.chooseStage(s.stageIndex + 1), child: Text('${stages[s.stageIndex + 1].name} aşamasına geç')))),
        const SectionTitle('Ölçümler'),
        LineRow(
          mark: const Icon(Icons.straighten),
          onTap: () => _addTest(context),
          trailing: const Icon(Icons.add),
          child: TwoLines('Seviye testi (EF SET 50)', '8–12 haftada bir. ${due('efset')}.')),
        for (final e in s.testsOf('efset'))
          _entry(context, s, e, '${e['score']} puan, ${efset(e['score'] as int).$1}'),
        LineRow(
          mark: const Icon(Icons.mic_none),
          onTap: () => _addRecord(context),
          trailing: const Icon(Icons.add),
          child: TwoLines('Konuşma kaydı ve yazı', 'Ayda bir. ${due('record')}.')),
        for (final e in s.testsOf('record')) _entry(context, s, e, e['note'] as String),
        if (weeks.isNotEmpty) const SectionTitle('Geçen haftalar'),
        for (final (i, x) in weeks)
          LineRow(
            child: TwoLines('${trDate(s.weekStart(i))} haftası: ${trMinutes(x.seconds)}',
                '${x.learned} kelime öğrenildi, ${x.introduced} yeni, ${x.speaking} konuşma günü')),
        const LineRow(rule: false, child: SizedBox(height: 40)),
      ]),
    );
  }

  Widget _num(BuildContext c, String n) =>
      Text(n, style: TextStyle(fontFamily: 'Andika', fontSize: 24, fontWeight: FontWeight.w700, color: Notebook.of(c).blue));

  Widget _entry(BuildContext context, Store s, Json e, String title) => LineRow(
        pad: 8,
        trailing: IconButton(
          tooltip: 'Sil', icon: const Icon(Icons.close, size: 20),
          onPressed: () async {
            if (await confirm(context, 'Ölçüm silinsin mi?', title, 'Sil')) s.saveTest({...e, 'del': true});
          }),
        child: TwoLines(title, trDate(DateTime.parse(e['date'] as String))));

  Future<void> _addTest(BuildContext context) => _form(context,
      title: 'EF SET 50 puanı', hint: '0–100 arası puan', number: true,
      help: '50 dakika sürer, ücretsizdir. Test tarayıcıda açılır.', link: ('Testi aç', 'https://www.efset.org/cefr/'),
      save: (s, v) {
        final n = int.tryParse(v);
        if (n == null || n < 0 || n > 100) return '0 ile 100 arasında bir sayı yaz.';
        s.saveTest({'type': 'efset', 'score': n});
        final (lv, i) = efset(n);
        if (i != s.stageIndex) {
          confirm(context, 'Seviyen $lv görünüyor', 'Plana göre aşaman ${stages[i].name}. Aşamayı ve kelime seviyelerini buna göre değiştireyim mi?', 'Değiştir')
              .then((ok) => ok ? s.chooseStage(i) : null);
        }
        return null;
      });

  Future<void> _addRecord(BuildContext context) => _form(context,
      title: 'Aylık kayıt', hint: 'Örneğin: 2 dk anlattım, 5 duraklama. W&I: B1',
      help: 'Her ay aynı konuyu 2 dakika anlatıp telefonunla kaydet ve ilk kayıtla karşılaştır. Write & Improve’un verdiği seviyeyi de yaz.',
      link: ('Write & Improve’u aç', 'https://writeandimprove.com/free'),
      save: (s, v) {
        if (v.isEmpty) return 'Kısa bir not yaz.';
        s.saveTest({'type': 'record', 'note': v});
        return null;
      });

  Future<void> _form(BuildContext context,
      {required String title, required String hint, required String help, required (String, String) link, required String? Function(Store, String) save, bool number = false}) {
    final c = TextEditingController(), s = StoreScope.read(context);
    String? err;
    return showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (_) => StatefulBuilder(
        builder: (x, set) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(x).bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: Theme.of(x).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(help, style: Theme.of(x).textTheme.bodyMedium),
            TextField(controller: c, keyboardType: number ? TextInputType.number : null, decoration: InputDecoration(hintText: hint, errorText: err)),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: () => openUrl(x, link.$2), child: Text(link.$1)),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                final e = save(s, c.text.trim());
                e == null ? Navigator.pop(x) : set(() => err = e);
              },
              child: const Text('Kaydet')),
          ]),
        ),
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.perDay, required this.today, required this.hours});
  final List<int> perDay;
  final int today, hours;
  @override
  Widget build(BuildContext context) {
    final k = Notebook.of(context), goal = hours * 3600;
    final top = max(goal, perDay.reduce(max));
    const h = 96.0;
    return Column(children: [
      SizedBox(
        height: h,
        child: Stack(children: [
          Positioned(left: 0, right: 0, top: h - h * goal / top, child: Container(height: 1, color: k.pencil)),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Semantics(
                  label: '${weekdays[i]} ${trMinutes(perDay[i])}',
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    height: perDay[i] == 0 ? 2 : max(4, h * perDay[i] / top),
                    decoration: BoxDecoration(
                      color: perDay[i] == 0 ? k.line : k.blue, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))),
                ),
              ),
          ]),
        ]),
      ),
      const SizedBox(height: 6),
      Row(children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Text(const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][i], textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: i + 1 == today ? k.ink : k.pencil, fontWeight: i + 1 == today ? FontWeight.w700 : FontWeight.w400))),
      ]),
      const SizedBox(height: 6),
      Align(alignment: Alignment.centerLeft, child: Text('Yatay çizgi günlük $hours saat', style: TextStyle(fontSize: 13, color: k.pencil))),
    ]);
  }
}

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../core/srs.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'speak.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final t = context.text;
    final w = s.week(), last = s.week(1);
    final tests = s.tests;
    final monthly = s.recordings.where((r) => r.kind == 'monthly').toList();
    final others = s.recordings.where((r) => r.kind != 'monthly').toList();
    final stage = s.stage;
    return Scaffold(
      appBar: AppBar(title: const Text('İlerleme')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bu hafta ${hours(w.minutes)}', style: t.headlineSmall),
                Text('Geçen hafta ${hours(last.minutes)}', style: t.bodySmall),
                const SizedBox(height: 16),
                _WeekBars(w.perDay, s.dailyMinutes, s.now().weekday),
                const SizedBox(height: 14),
                _line(context, 'Yeni kelime', '${w.learned}'),
                _line(context, 'Partnerle konuşma', '${w.talks} / 2'),
                _line(context, 'Çalışılan gün', '${w.activeDays} / 7'),
              ],
            ),
          ),
          const SectionTitle('Kelimeler'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line(context, 'Uygulamada öğrendiğin', '${s.learnedCount}'),
                _line(
                  context,
                  'Kalıcı (3 hafta ve üstü aralık)',
                  '${s.matureCount}',
                ),
                _line(context, '“Zaten biliyorum” dediğin', '${s.knownCount}'),
                const SizedBox(height: 8),
                Text(
                  'Bu aşamanın toplam kelime hedefi ${stage.words}. Uygulamadan önce bildiklerin de bu sayıya dahil.',
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
          SectionTitle('Aşaman: ${stage.name}'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stage.focus, style: t.bodyMedium),
                const SizedBox(height: 6),
                Text(
                  'Bu hızla yaklaşık ${s.dailyMinutes >= 120 ? stage.time120 : stage.time60} sürer.',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 6),
                for (final (i, c) in stage.canDo.indexed)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(c),
                    value: s.canDo(s.stageIndex, i),
                    onChanged: (v) => s.setCanDo(s.stageIndex, i, v!),
                  ),
                if (s.stageIndex < stages.length - 1 &&
                    [
                      for (var i = 0; i < stage.canDo.length; i++)
                        s.canDo(s.stageIndex, i),
                    ].every((x) => x))
                  FilledButton(
                    onPressed: () async {
                      final next = stages[s.stageIndex + 1].name;
                      if (await context.confirm(
                        '$next aşamasına geçilsin mi?',
                        'Yeni kelimeler bir üst seviyeden gelmeye başlar.',
                        'Geç',
                      )) {
                        await s.setting('stage', s.stageIndex + 1);
                      }
                    },
                    child: const Text('Sonraki aşamaya geç'),
                  ),
              ],
            ),
          ),
          SectionTitle(
            'Seviye testi',
            trailing: TextButton(
              onPressed: () => _addTest(context, s),
              child: const Text('Puan ekle'),
            ),
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_testHint(s), style: t.bodyMedium),
                for (final x in tests.reversed)
                  Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(x.level, style: t.titleMedium),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LinearProgressIndicator(
                              value: x.score / 100,
                              minHeight: 10,
                              borderRadius: BorderRadius.circular(5),
                              backgroundColor: context.pal.line,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${x.score} puan, ${dateShort(x.at)}',
                              style: t.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sonucu sil',
                        icon: Icon(Icons.close, color: context.pal.muted),
                        onPressed: () async {
                          if (await context.confirm(
                            'Test sonucu silinsin mi?',
                            '${x.score} puan, ${dateShort(x.at)}',
                            'Sil',
                          )) {
                            await s.deleteTest(x.id);
                          }
                        },
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => context.open('https://www.efset.org/cefr/'),
                  child: const Text('EF SET testini aç'),
                ),
              ],
            ),
          ),
          const SectionTitle('Aylık konuşma kaydı'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  monthly.isEmpty
                      ? 'Aynı konuyu her ay 2 dakika anlat. İlk kaydını bugün al, sonra farkı duy.'
                      : 'Son kaydını ilk kaydınla karşılaştır.',
                  style: t.bodyMedium,
                ),
                if (monthly.length > 1) RecordingTile(monthly.last),
                if (monthly.isNotEmpty) RecordingTile(monthly.first),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () =>
                      context.push(const SpeakScreen(SpeakMode.monthly)),
                  child: const Text('2 dakika kaydet'),
                ),
              ],
            ),
          ),
          if (others.isNotEmpty) ...[
            const SectionTitle('Diğer kayıtlar'),
            Panel(
              padding: 8,
              child: Column(
                children: [
                  for (final r in others.reversed.take(12)) RecordingTile(r),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _testHint(AppStore s) {
    if (s.tests.isEmpty) {
      return 'Henüz puan yok. Testi çöz ve sonucunu ekle; her 8–12 haftada bir yenile.';
    }
    final days = daysBetween(s.tests.last.at, s.now());
    if (days >= 84) {
      return 'Son testin üzerinden ${days ~/ 7} hafta geçti. Yeniden ölçme zamanı.';
    }
    if (days >= 56) return 'Artık yeniden test çözebilirsin.';
    return 'Sonraki test ${((56 - days) / 7).ceil()} hafta sonra. Puanın hep artmaması normal.';
  }

  static Future<void> _addTest(BuildContext context, AppStore s) async {
    final v = await context.sheet<int>(const _ScoreSheet());
    if (v == null || !context.mounted) return;
    await s.addTest(v);
    final target = stageForLevel(levelForScore(v));
    if (target == s.stageIndex || !context.mounted) return;
    if (await context.confirm(
      'Aşaman ${stages[target].name} olsun mu?',
      '$v puan ${levelForScore(v)} seviyesine denk geliyor.',
      'Değiştir',
    )) {
      await s.setting('stage', target);
    }
  }
}

Widget _line(BuildContext context, String a, String b) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Row(
    children: [
      Expanded(child: Text(a, style: context.text.bodyMedium)),
      Text(b, style: context.text.titleMedium),
    ],
  ),
);

class _ScoreSheet extends StatefulWidget {
  const _ScoreSheet();
  @override
  State<_ScoreSheet> createState() => _ScoreSheetState();
}

class _ScoreSheetState extends State<_ScoreSheet> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = int.tryParse(_c.text);
    final ok = v != null && v >= 1 && v <= 100;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Test puanı ekle', style: context.text.titleLarge),
        const SizedBox(height: 14),
        TextField(
          controller: _c,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'EF SET 50 puanı',
            helperText: ok
                ? 'Seviye ${levelForScore(v)}'
                : '1 ile 100 arasında',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: ok ? () => Navigator.pop(context, v) : null,
          child: const Text('Puanı kaydet'),
        ),
      ],
    );
  }
}

/// Haftanın günleri; kesik çizgi günlük hedef.
class _WeekBars extends StatelessWidget {
  const _WeekBars(this.minutes, this.target, this.today);
  final List<int> minutes;
  final int target, today;

  @override
  Widget build(BuildContext context) {
    const names = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    const h = 90.0;
    final top = max(target, minutes.reduce(max)).toDouble();
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        SizedBox(
          height: h + 18,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: h * target / top,
                child: Row(
                  children: [
                    Expanded(child: Divider(color: context.pal.muted)),
                    const SizedBox(width: 6),
                    Text('$target dk', style: context.text.labelSmall),
                  ],
                ),
              ),
              Positioned.fill(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, m) in minutes.indexed)
                      Expanded(
                        child: Semantics(
                          label: '${names[i]}: $m dakika',
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 7),
                            height: max(3, h * m / top),
                            decoration: BoxDecoration(
                              color: m == 0 ? context.pal.line : primary,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final (i, n) in names.indexed)
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    n,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: context.text.labelSmall?.copyWith(
                      fontWeight: i + 1 == today ? FontWeight.w800 : null,
                      color: i + 1 == today
                          ? context.pal.ink
                          : context.pal.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Pazar günkü haftalık kontrol: sayılar ve gelecek hafta için öneri.
class WeeklyCheckScreen extends StatelessWidget {
  const WeeklyCheckScreen({super.key});

  static List<String> advice(AppStore s) {
    final w = s.week();
    return [
      if (w.activeDays < 5)
        'Bu hafta ${w.activeDays} gün çalıştın. Gerekirse süreyi kısalt ama gün atlama.',
      if (w.talks < 2)
        'Partnerle konuşma ${w.talks} kez oldu. Gelecek hafta için şimdiden iki gün ayarla.',
      if (s.reviewsLeft > 60)
        'Birikmiş ${s.reviewsLeft} tekrar var. Günlük yeni kelime sayısını azalt.',
      if (s.topErrorTopic case (final topic, _))
        'Gelecek haftanın gramer konusu: $topic.',
      if (w.activeDays >= 5 && w.talks >= 2)
        'Rutin oturmuş görünüyor, aynen devam et.',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final w = s.week();
    final t = context.text;
    return Scaffold(
      appBar: AppBar(title: const Text('Haftalık kontrol')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              children: [
                _line(context, 'Toplam çalışma', hours(w.minutes)),
                _line(context, 'Yeni kelime', '${w.learned}'),
                _line(context, 'Partnerle konuşma', '${w.talks} / 2'),
                _line(context, 'Çalışılan gün', '${w.activeDays} / 7'),
              ],
            ),
          ),
          const SectionTitle('Gelecek hafta için'),
          for (final a in advice(s))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(child: Text(a, style: t.bodyLarge)),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await s.addMinutes(BlockId.weekly, 5);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Kontrolü tamamla'),
          ),
        ],
      ),
    );
  }
}

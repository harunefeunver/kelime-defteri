import 'dart:math';

/// Kullanıcının bir karta verdiği cevap.
enum Rating { again, hard, good, easy }

DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

/// Yaz saati geçişlerinden etkilenmeyen gün toplama.
DateTime addDays(DateTime t, int n) => DateTime(t.year, t.month, t.day + n);

int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

String dayKey(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// Çalıştırmalar arasında değişmeyen basit bir özet (String.hashCode değişebilir).
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// Bir kelimenin tekrar durumu. SM-2 temelli, Anki'ye benzer adımlarla.
class CardState {
  const CardState({
    required this.id,
    required this.introduced,
    required this.due,
    this.step = 0,
    this.interval = 0,
    this.ease = 2.5,
    this.reps = 0,
    this.lapses = 0,
    this.history = const [],
  });

  final String id;
  final DateTime introduced;
  final DateTime due;

  /// Öğrenme adımı. -1: kart artık günlük aralıklarla soruluyor.
  final int step;
  final int interval;
  final double ease;
  final int reps;
  final int lapses;

  /// Kartın sorulduğu günler (son 12).
  final List<DateTime> history;

  bool get learning => step >= 0;
  bool get mature => !learning && interval >= 21;

  Map<String, dynamic> toJson() => {
    'in': introduced.millisecondsSinceEpoch,
    'due': due.millisecondsSinceEpoch,
    'step': step,
    'iv': interval,
    'ease': ease,
    'reps': reps,
    'lapses': lapses,
    'hist': [for (final h in history) dayKey(h)],
  };

  factory CardState.fromJson(String id, Map<String, dynamic> j) => CardState(
    id: id,
    introduced: DateTime.fromMillisecondsSinceEpoch(j['in'] as int),
    due: DateTime.fromMillisecondsSinceEpoch(j['due'] as int),
    step: j['step'] as int,
    interval: j['iv'] as int,
    ease: (j['ease'] as num).toDouble(),
    reps: j['reps'] as int,
    lapses: j['lapses'] as int,
    history: [for (final h in j['hist'] as List) DateTime.parse(h as String)],
  );
}

class Srs {
  static const learnSteps = [Duration(minutes: 1), Duration(minutes: 10)];
  static const maxInterval = 365;
  static const minEase = 1.3;

  static CardState fresh(String id, DateTime now) =>
      CardState(id: id, introduced: now, due: now);

  static CardState answer(CardState c, Rating r, DateTime now) {
    final today = dayOf(now);
    final history = [...c.history];
    if (history.isEmpty || history.last != today) history.add(today);
    if (history.length > 12) history.removeRange(0, history.length - 12);

    CardState next({
      required DateTime due,
      int? step,
      int? interval,
      double? ease,
      int? lapses,
    }) => CardState(
      id: c.id,
      introduced: c.introduced,
      due: due,
      step: step ?? c.step,
      interval: interval ?? c.interval,
      ease: ease ?? c.ease,
      reps: c.reps + 1,
      lapses: lapses ?? c.lapses,
      history: history,
    );

    CardState graduate(int days) =>
        next(due: addDays(today, days), step: -1, interval: days);

    if (c.learning) {
      // interval > 0 ise kart unutulup yeniden öğreniliyor demektir.
      final relearn = c.interval > 0;
      switch (r) {
        case Rating.again:
          return next(due: now.add(learnSteps.first), step: 0);
        case Rating.hard:
          return next(due: now.add(const Duration(minutes: 6)));
        case Rating.good:
          if (!relearn && c.step + 1 < learnSteps.length) {
            return next(due: now.add(learnSteps[c.step + 1]), step: c.step + 1);
          }
          return graduate(relearn ? c.interval : 1);
        case Rating.easy:
          return graduate(relearn ? c.interval + 1 : 4);
      }
    }

    if (r == Rating.again) {
      return next(
        due: now.add(learnSteps.last),
        step: 0,
        interval: max(1, (c.interval * 0.2).round()),
        ease: max(minEase, c.ease - 0.2),
        lapses: c.lapses + 1,
      );
    }

    final late = max(0, daysBetween(c.due, today));
    final hard = _clamp(max(c.interval + 1, (c.interval * 1.2).round()));
    final good = _clamp(
      max(hard + 1, _fuzz((c.interval + late / 2) * c.ease, c)),
    );
    final easy = _clamp(
      max(good + 1, _fuzz((c.interval + late) * c.ease * 1.3, c)),
    );
    final (days, ease) = switch (r) {
      Rating.hard => (hard, max(minEase, c.ease - 0.15)),
      Rating.easy => (easy, c.ease + 0.15),
      _ => (good, c.ease),
    };
    return next(due: addDays(today, days), interval: days, ease: ease);
  }

  static int _clamp(int d) => min(maxInterval, d);

  /// Aynı gün öğrenilen kartlar hep aynı güne yığılmasın diye ±%5 oynatır.
  /// Kart ve tekrar sayısına bağlı olduğu için önizleme ile sonuç hep aynıdır.
  static int _fuzz(double days, CardState c) {
    if (days < 5) return days.round();
    final f = (stableHash('${c.id}${c.reps}') % 1000) / 1000;
    return (days * (0.95 + f * 0.1)).round();
  }

  /// "İyi" denirse sırayla gelecek tekrarların bugüne uzaklığı (gün).
  static List<int> forecast(CardState c, DateTime now, {int count = 5}) {
    final out = <int>[];
    var s = c;
    var t = now;
    while (out.length < count) {
      s = answer(s, Rating.good, t);
      t = s.due;
      final d = daysBetween(now, s.due);
      if (!s.learning && d > 0) out.add(d);
      if (s.interval >= maxInterval) break;
    }
    return out;
  }

  static String label(CardState c, Rating r, DateTime now) {
    final n = answer(c, r, now);
    if (n.learning) {
      return '${max(1, (n.due.difference(now).inSeconds / 60).round())} dk';
    }
    return daysLabel(n.interval);
  }

  static String daysLabel(int d) {
    if (d < 30) return '$d gün';
    if (d < 365) {
      final m = d / 30;
      final s = m >= 10 || m == m.roundToDouble()
          ? m.round().toString()
          : m.toStringAsFixed(1).replaceAll('.', ',');
      return '${s.replaceAll(',0', '')} ay';
    }
    return '1 yıl';
  }
}

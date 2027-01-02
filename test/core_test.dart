import 'package:aralik/core/plan.dart';
import 'package:aralik/core/srs.dart';
import 'package:aralik/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  // 2027-01-04 pazartesi
  var clock = DateTime(2027, 1, 4, 9);
  Future<AppStore> open() => AppStore.open(
    factory: databaseFactoryFfiNoIsolate,
    path: inMemoryDatabasePath,
    now: () => clock,
  );
  setUp(() => clock = DateTime(2027, 1, 4, 9));

  group('tekrar algoritması', () {
    test('yeni kart iki "iyi" ile ertesi güne geçer, aralıklar büyür', () {
      final now = DateTime(2027, 1, 4, 9);
      var c = Srs.answer(Srs.fresh('x', now), Rating.good, now);
      expect(c.learning, true);
      c = Srs.answer(c, Rating.good, now);
      expect(c.interval, 1);
      expect(c.due, DateTime(2027, 1, 5));
      var last = 1;
      for (var i = 0; i < 5; i++) {
        c = Srs.answer(c, Rating.good, c.due);
        expect(c.interval, greaterThan(last));
        last = c.interval;
      }
      expect(c.mature, true);
    });

    test('her durumda zor < iyi < kolay', () {
      for (var iv = 1; iv < 120; iv++) {
        final c = CardState(
          id: 'w$iv',
          introduced: DateTime(2026),
          due: DateTime(2027, 1, 4),
          step: -1,
          interval: iv,
          ease: 1.3,
          reps: 5,
        );
        final d = [
          for (final r in [Rating.hard, Rating.good, Rating.easy])
            Srs.answer(c, r, DateTime(2027, 1, 4)).interval,
        ];
        expect(d[0] < d[1] && d[1] < d[2], true, reason: '$iv: $d');
      }
    });

    test('unutulan kart kısalır ve 10 dakika sonra sorulur', () {
      final now = DateTime(2027, 1, 4, 9);
      final c = CardState(
        id: 'x',
        introduced: now,
        due: now,
        step: -1,
        interval: 50,
        reps: 6,
      );
      final f = Srs.answer(c, Rating.again, now);
      expect(f.due.difference(now).inMinutes, 10);
      expect(f.lapses, 1);
      final back = Srs.answer(f, Rating.good, now);
      expect(back.interval, 10);
      expect(back.learning, false);
    });
  });

  test('deste eksiksiz yüklenir, her cümlede hedef kelime var', () async {
    final s = await open();
    expect(s.builtin.length, greaterThan(7500));
    expect(s.builtin.map((w) => w.level).toSet(), levels.toSet());
    expect(
      s.builtin.map((w) => w.id.toLowerCase()).toSet().length,
      s.builtin.length,
    );
    for (final w in s.builtin) {
      expect(w.parts.$1 + w.parts.$2 + w.parts.$3, w.plain);
      expect(w.sentence.contains('*'), true, reason: w.id);
    }
  });

  test(
    'B1 aşamasında yeni kelimeler B1 ile başlar, kendi kelimen öne geçer',
    () async {
      final s = await open();
      await s.finishOnboarding(
        stage: stageForLevel('B1'),
        minutes: 60,
        score: 45,
      );
      expect(s.tests.single.level, 'B1');
      expect(s.newQueue.first.level, 'B1');
      expect(s.newQueue.any((w) => w.level == 'A1'), false);
      await s.saveWord(
        text: 'deploy',
        meaning: 'yayına almak',
        sentence: 'We deployed it.',
      );
      expect(s.newQueue.first.text, 'deploy');
      expect(s.newQueue.first.parts.$2, 'deployed');
      await s.saveWord(text: 'yakshave', meaning: 'tuhaflık', waiting: true);
      expect(s.newQueue.any((w) => w.text == 'yakshave'), false);
    },
  );

  test('günlük yeni kart sınırı aşılmaz ve oturum biter', () async {
    final s = await open();
    await s.finishOnboarding(stage: 3, minutes: 60);
    var n = 0;
    CardState? c;
    while ((c = s.nextCard()) != null) {
      await s.answer(c!, Rating.good);
      expect(++n, lessThan(100));
    }
    expect(s.introducedToday, 12);
    expect(s.left, 0);
    expect(s.today.reviews, 24);
    clock = DateTime(2027, 1, 5, 9);
    expect(s.reviewsLeft, 12);
    expect(s.newToday, 12);
  });

  test('bir gün kaçınca ve pazarları yeni kelime açılmaz', () async {
    final s = await open();
    await s.finishOnboarding(stage: 3, minutes: 60);
    await s.answer(s.nextCard()!, Rating.easy);
    clock = DateTime(2027, 1, 6, 9);
    expect(s.catchUp, true);
    expect(s.newToday, 0);
    await s.allowNewToday();
    expect(s.newToday, 12);
    clock = DateTime(2027, 1, 10, 9);
    await s.addMinutes(BlockId.listen, 20);
    expect(s.lightDay, true);
    expect(s.newToday, 0);
  });

  test('geri al kartı ve günü eski haline döndürür', () async {
    final s = await open();
    await s.finishOnboarding(stage: 3, minutes: 60);
    final c = s.nextCard()!;
    final d = DayLog(s.today.toJson());
    await s.answer(c, Rating.good);
    await s.undo(c, d);
    expect(s.cards, isEmpty);
    expect(s.today.reviews, 0);
    expect(s.nextCard()!.id, c.id);
  });

  test('yedek ikinci cihazda birleşir, silinen geri gelmez', () async {
    final a = await open(), b = await open();
    await a.finishOnboarding(stage: 3, minutes: 120);
    await a.answer(a.nextCard()!, Rating.good);
    await a.addMinutes(BlockId.listen, 20);
    await a.saveError(
      wrong: 'I am agree',
      right: 'I agree',
      topic: 'Fiil kalıpları',
    );
    await b.importJson(a.exportJson());
    expect(b.onboarded, true);
    expect(b.cards.length, 1);
    expect(b.errors.single.right, 'I agree');

    clock = clock.add(const Duration(minutes: 5));
    await b.deleteError(b.errors.single.id);
    await b.addMinutes(BlockId.read, 10);
    await b.importJson(a.exportJson());
    expect(b.errors, isEmpty);
    await a.importJson(b.exportJson());
    await a.importJson(b.exportJson());
    expect(a.errors, isEmpty);
    expect(a.today.total, 30);
    expect(() => a.importJson('{"x":1}'), throwsFormatException);
  });

  test('toplu ekleme satırları ayırır, var olanı atlar', () async {
    final s = await open();
    final n = await s.importLines(
      'deploy | yayına almak | We deployed it.\nachieve | x\nbozuk satır\nrefactor;yeniden düzenlemek',
    );
    expect(n, 2);
  });

  test('haftalık rutin plana uyar', () {
    for (var d = 1; d <= 6; d++) {
      expect(blocksFor(d, 60).fold(0, (a, b) => a + b.minutes), 60);
      expect(blocksFor(d, 120).fold(0, (a, b) => a + b.minutes), 120);
    }
    expect(levelForScore(50), 'B1');
    expect(levelForScore(51), 'B2');
    expect(levelForScore(71), 'C2');
    expect(stages[stageForLevel('C1')].from, 'C1');
  });
}

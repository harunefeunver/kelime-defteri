import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' show Rating;
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:kelime/plan.dart';
import 'package:kelime/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late DateTime now;
  late Store s;

  Future<Store> fresh() async {
    await Hive.close();
    dir = Directory.systemTemp.createTempSync('kelime');
    Hive.init(dir.path);
    final x = Store(clock: () => now);
    await x.open();
    return x;
  }

  setUp(() async {
    now = DateTime(2027, 1, 4, 10); // pazartesi
    s = await fresh();
    s.set({'onboarded': true, 'stage': 3, 'hours': 1});
  });
  tearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  /// Kuyruk bitene kadar cevap verir; verilen cevap sayısını döner.
  int studyAll([Rating r = Rating.good]) {
    var n = 0;
    for (Word? w; (w = s.queue().next) != null; n++) {
      if (n > 2000) fail('kuyruk bitmiyor');
      s.rate(w!, r, seconds: 10);
      now = now.add(const Duration(seconds: 30));
    }
    return n;
  }

  test('deste: her kelimenin cümlesi, anlamı ve telaffuzu var', () {
    expect(s.words.length, greaterThan(700));
    for (final w in s.words.values) {
      expect(w.parts.any((p) => p.$2), isTrue, reason: w.id);
      expect(w.meaning, isNotEmpty);
      expect(w.ipa, isNotEmpty);
    }
  });

  test('yeni kartlar günlük sınırda durur ve aşamanın ilk seviyesinden başlar', () {
    expect(s.queue().fresh.length, 12);
    expect(s.queue().fresh.every((w) => w.level == 'B1'), isTrue);
    studyAll();
    expect(s.todayRec['new'], 12);
    expect(s.isDone('vocab'), isTrue);
    expect(s.secondsToday('vocab'), greaterThan(0));
  });

  test('ertesi gün önce tekrarlar gelir', () {
    studyAll(Rating.easy);
    now = DateTime(2027, 1, 5, 9);
    for (var i = 0; i < 20 && s.queue().reviews.isEmpty; i++) {
      studyAll();
      now = now.add(const Duration(days: 1));
    }
    final q = s.queue();
    expect(q.reviews, isNotEmpty);
    expect(q.next, q.learning.firstOrNull ?? q.reviews.first);
  });

  test('gün kaçırınca ve pazar günü yeni kart açılmaz, istenirse açılır', () {
    studyAll();
    now = DateTime(2027, 1, 5, 9);
    expect(s.newPause, NewPause.none);
    // Uzun ara: tekrarların hepsinin zamanı gelmiş olur.
    now = DateTime(2027, 1, 20, 9);
    expect(s.missedDays, 15);
    expect(s.newPause, NewPause.missedDay);
    expect(s.queue().fresh, isEmpty);
    studyAll();
    expect(s.newPause, NewPause.missedDay);
    expect(s.todayRec['new'], 0);
    for (final d in [21, 22, 23]) {
      now = DateTime(2027, 1, d, 9);
      expect(s.newPause, NewPause.none);
      studyAll();
    }
    now = DateTime(2027, 1, 24, 9);
    expect(s.newPause, NewPause.sunday);
    s.allowNewToday();
    expect(s.queue().fresh, isNotEmpty);
  });

  test('gün kaçırınca tekrarı gelen kart yoksa yeni kart açıktır', () {
    s.completeBlock('listen', 600);
    now = DateTime(2027, 1, 7, 9);
    expect(s.missedDays, 2);
    expect(s.newPause, NewPause.none);
    studyAll();
    expect(s.todayRec['new'], 12);
  });

  test('ilk gün pazar ise yeni kart açıktır', () {
    now = DateTime(2027, 1, 3, 9);
    expect(s.newPause, NewPause.none);
  });

  test('gün 03.00’te değişir', () {
    expect(dayKey(studyDay(DateTime(2027, 1, 5, 2, 59))), '2027-01-04');
    expect(dayKey(studyDay(DateTime(2027, 1, 5, 3))), '2027-01-05');
  });

  test('geri alma kartı ve günlük sayacı eski haline getirir', () {
    final w = s.queue().next!;
    s.rate(w, Rating.good, seconds: 5);
    expect(s.todayRec['new'], 1);
    s.undo();
    expect(w.status, WordStatus.fresh);
    expect(s.todayRec['new'], 0);
    expect(s.secondsToday('vocab'), 0);
    expect(s.canUndo, isFalse);
  });

  test('tekrarlayan doğru cevaplarla kelime öğrenilir, unutunca geri düşer', () {
    final w = s.queue().next!;
    for (var i = 0; i < 12 && w.status != WordStatus.learned; i++) {
      s.rate(w, Rating.good);
      now = w.card!.due.toLocal();
    }
    expect(w.status, WordStatus.learned);
    expect(w.rec['ld'], isNotNull);
    s.rate(w, Rating.again);
    expect(w.status, WordStatus.learning);
    expect(w.rec['ld'], isNull);
  });

  test('bir kez görülen kelime karta çıkana kadar sırada değil', () {
    s.addWord('deadline', 'son tarih', 'The deadline is Friday.', pending: true);
    expect(s.queue().fresh.any((w) => w.id == 'deadline'), isFalse);
    s.promote(s.words['deadline']!);
    expect(s.queue().fresh.first.id, 'deadline');
    expect(s.words['deadline']!.sentence, 'The *deadline* is Friday.');
  });

  test('toplu ekleme eksik ve var olan satırları atlar', () {
    expect(s.importLines('deadline;son tarih;Meet the deadline.\nachieve;başarmak\nboş satır\n\nsprint\tkoşu'), (2, 2));
  });

  test('sayaç kapanıp açılınca süreyi korur', () async {
    s.startTimer('listen', [1200], 'Dinleme');
    now = now.add(const Duration(minutes: 5));
    s.toggleTimer();
    now = now.add(const Duration(minutes: 30));
    expect(s.timerElapsed, 300);
    s.toggleTimer();
    final again = Store(clock: () => now);
    await again.open();
    now = now.add(const Duration(hours: 5));
    expect(again.timerElapsed, 1200);
    again.finishTimer(save: true);
    expect(again.secondsToday('listen'), 1200);
    expect(again.isDone('listen'), isTrue);
    expect(again.timer, isNull);
  });

  test('veriler yeniden açılınca durur', () async {
    studyAll();
    s.saveError({'wrong': 'I go yesterday', 'right': 'I went yesterday', 'topic': 'Zamanlar'});
    final again = Store(clock: () => now);
    await again.open();
    expect(again.todayRec['new'], 12);
    expect(again.errors.length, 1);
    expect(again.topTopic, ('Zamanlar', 1));
  });

  test('yedek iki cihazı birleştirir, son çalışılan kazanır', () async {
    final a = s.queue().fresh[0].id, b = s.queue().fresh[1].id;
    s.rate(s.words[a]!, Rating.good, seconds: 20);
    s.addWord('deadline', 'son tarih', '');
    final backup = s.exportJson();
    Hive.close();
    s = await fresh();
    now = now.add(const Duration(hours: 1));
    s.rate(s.words[b]!, Rating.good, seconds: 50);
    s.markKnown(s.words[a]!, true); // daha yeni
    await s.importJson(backup);
    expect(s.words[a]!.status, WordStatus.known);
    expect(s.words[b]!.status, WordStatus.learning);
    expect(s.words['deadline']!.meaning, 'son tarih');
    expect(s.secondsToday('vocab'), 50);
    expect(s.onboarded, isTrue);
  });

  test('bozuk yedek hiçbir şeyi değiştirmez', () async {
    studyAll();
    final before = s.exportJson();
    for (final bad in ['{}', 'x', jsonEncode({'app': 'kelime-defteri', 'cards': {'achieve': {'u': 9999999999999, 'f': {'state': 'x'}}}})]) {
      await expectLater(s.importJson(bad), throwsA(anything));
    }
    expect(s.exportJson(), before);
  });

  test('silinen kelime eski yedekle geri gelmez', () async {
    s.addWord('deadline', 'son tarih', '');
    final backup = s.exportJson();
    now = now.add(const Duration(minutes: 1));
    s.deleteWord(s.words['deadline']!);
    await s.importJson(backup);
    expect(s.words.containsKey('deadline'), isFalse);
  });

  test('EF SET puanı plandaki seviyeye denk gelir', () {
    expect([30, 31, 41, 50, 51, 61].map((p) => efset(p).$1), ['A1', 'A2', 'B1', 'B1', 'B2', 'C1']);
  });

  test('blok süreleri plandaki 60 ve 120 dakikayı verir', () {
    int sum(int h) => blocksFor(1, h).fold(0, (a, b) => a + b.minutes);
    expect((sum(1), sum(2)), (60, 120));
  });
}

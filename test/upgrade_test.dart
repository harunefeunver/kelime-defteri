import 'dart:io';

import 'package:aralik/core/plan.dart';
import 'package:aralik/core/srs.dart';
import 'package:aralik/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Güncelleme, yayımlanmış sürümlerin ilerlemesini bozmamalı.
///
/// fixtures/v2.0.0.db, 2.0.0 ile oluşturulmuş gerçek bir veritabanıdır. Bu testler
/// kırılırsa testi değil kodu düzelt: eski kayıtlar okunabilir kalmalı.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory dir;
  late String path;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('kelime');
    path = '${dir.path}/aralik.db';
    File('test/fixtures/v2.0.0.db').copySync(path);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<AppStore> open() => AppStore.open(
    factory: databaseFactoryFfiNoIsolate,
    path: path,
    now: () => DateTime(2027, 1, 9, 9),
  );

  test('2.0.0 ilerlemesi eksiksiz açılır', () async {
    final s = await open();
    expect(s.onboarded, true);
    expect(s.stageIndex, 3);
    expect(s.dailyMinutes, 120);
    expect(s.newPerDay, 5);
    expect(s.accent, 'en-US');
    expect(s.reminderOn, true);
    expect(s.reminderMinute, 1170);
    expect(s.picked(Skill.listen)?.id, '6min');

    expect(s.cards.length, 30);
    expect(s.cards.values.fold(0, (a, c) => a + c.interval), 121);
    expect(s.cards.values.fold(0, (a, c) => a + c.reps), 115);
    expect(s.findWord('deploy')?.meaning, 'yayına almak');
    expect(s.findWord('yakshave')?.waiting, true);
    expect(s.isKnown('achieve'), true);

    expect(s.days.length, 6);
    expect(s.days.values.fold(0, (a, d) => a + d.reviews), 115);
    expect(s.week().minutes, 120);
    expect(s.week().talks, 1);

    expect(s.errors.single.right, 'I agree');
    expect(s.writings.single.text, 'Hello there.');
    expect(s.recordings.single.file, 'a.m4a');
    expect(s.tests.single.score, 45);
    expect(s.canDo(3, 0), true);
    expect(s.running?.block, BlockId.read);
    await s.close();
  });

  test('güncellemeden sonra çalışmaya devam edilir ve kayıt kalıcıdır', () async {
    var s = await open();
    final id = s.cards.keys.first;
    final before = s.cards[id]!;
    await s.answer(before, Rating.good);
    await s.close();
    s = await open();
    expect(s.cards.length, 30);
    expect(s.cards[id]!.reps, before.reps + 1);
    await s.close();
  });

  test('bozuk bir kayıt diğerlerini ve açılışı engellemez', () async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(path);
    for (final (kind, json) in [
      ('card', '{"in":"?"}'),
      ('word', '{}'),
      ('day', '{"min":{"x":"y"}}'),
      ('card', 'json değil'),
    ]) {
      await db.insert('kv', {
        'kind': kind,
        'id': json == '{"in":"?"}' ? 'abandon' : 'bozuk',
        'json': json,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await db.close();
    final s = await open();
    expect(s.cards.length, greaterThanOrEqualTo(29));
    expect(s.days.length, 6);
    await s.close();
  });

  test('yayımlanmış hiçbir kelime desteden çıkmaz', () async {
    // Desteden çıkan kelimenin kartı ekranda kaybolur.
    final s = await open();
    final now = {for (final w in s.builtin) w.id};
    final old = File('test/fixtures/v2.0.0_kelimeler.txt').readAsLinesSync();
    expect(old.length, greaterThan(7500));
    expect([for (final w in old) if (!now.contains(w)) w], isEmpty);
    await s.close();
  });

  test('uygulama kimliği ve veritabanı adı sabittir', () {
    expect(
      File('android/app/build.gradle.kts').readAsStringSync(),
      contains('applicationId = "com.harun.kelime"'),
    );
    expect(
      File('lib/core/store.dart').readAsStringSync(),
      contains("'aralik.db'"),
    );
  });
}

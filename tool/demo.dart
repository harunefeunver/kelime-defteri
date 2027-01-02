// Tanıtım görselleri için örnek kayıtlarla açılan uygulama:
//   flutter run --release -t tool/demo.dart
// Ayrı bir veritabanı kullanır, gerçek ilerlemeye dokunmaz.
import 'package:aralik/core/plan.dart';
import 'package:aralik/core/srs.dart';
import 'package:aralik/core/store.dart';
import 'package:aralik/main.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr');
  final real = DateTime.now();
  DateTime? fake;
  final s = await AppStore.open(
    path: inMemoryDatabasePath,
    now: () => fake ?? DateTime.now(),
  );
  const days = 40;
  fake = DateTime(real.year, real.month, real.day - days, 19);
  await s.finishOnboarding(stage: 2, minutes: 60, score: 38);
  for (var d = days; d > 0; d--) {
    fake = DateTime(real.year, real.month, real.day - d, 19);
    var n = 0;
    CardState? c;
    while ((c = s.nextCard()) != null && n++ < 80) {
      final h = stableHash('${c!.id}$d') % 10;
      await s.answer(
        c,
        h == 0
            ? Rating.again
            : h < 3
            ? Rating.easy
            : Rating.good,
      );
    }
    for (final b in s.todayBlocks) {
      if (stableHash('${b.id.name}$d') % 5 == 0) continue;
      await s.addMinutes(b.id, b.minutes, talk: b.task == OutputTask.partner);
    }
    if (d == 30) await s.addTest(43);
    if (d == 2) await s.addTest(48);
    final e = switch (d) {
      12 => ('I am agree with you.', 'I agree with you.', 'Fiil kalıpları'),
      8 => ('She suggested me to go.', 'She suggested that I go.', 'Fiil kalıpları'),
      5 => ('I have seen him yesterday.', 'I saw him yesterday.', 'Zamanlar'),
      3 => ('We discussed about the plan.', 'We discussed the plan.', 'Edatlar'),
      1 => ('I look forward to meet you.', 'I look forward to meeting you.', 'Fiil kalıpları'),
      _ => null,
    };
    if (e != null) await s.saveError(wrong: e.$1, right: e.$2, topic: e.$3);
  }
  fake = null;
  await s.addMinutes(BlockId.listen, 20);
  runApp(AralikApp(store: s));
}

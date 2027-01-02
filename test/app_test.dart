import 'package:aralik/core/plan.dart';
import 'package:aralik/core/srs.dart';
import 'package:aralik/core/store.dart';
import 'package:aralik/main.dart';
import 'package:aralik/screens/about.dart';
import 'package:aralik/screens/block_timer.dart';
import 'package:aralik/screens/notebook.dart';
import 'package:aralik/screens/placement.dart';
import 'package:aralik/screens/progress.dart';
import 'package:aralik/screens/settings.dart';
import 'package:aralik/screens/speak.dart';
import 'package:aralik/ui/common.dart';
import 'package:aralik/ui/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final now = DateTime(2027, 1, 4, 9);

  setUp(() async {
    await initializeDateFormatting('tr');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_tts'),
          (_) async => 1,
        );
  });

  Future<AppStore> store(WidgetTester t, {bool ready = true}) async =>
      (await t.runAsync(() async {
        final s = await AppStore.open(
          factory: databaseFactoryFfiNoIsolate,
          path: inMemoryDatabasePath,
          now: () => now,
        );
        if (ready) await s.finishOnboarding(stage: 3, minutes: 120, score: 45);
        return s;
      }))!;

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(375 * 2, 720 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.runAsync(() async {
      await t.tap(f);
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    await t.pumpAndSettle();
  }

  testWidgets('kurulumdan ilk kartın cevaplanmasına kadar', (t) async {
    phone(t);
    final s = await store(t, ready: false);
    await t.pumpWidget(AralikApp(store: s));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byType(TextField),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.enterText(find.byType(TextField), '45');
    await t.pump();
    expect(find.text('Seviyen B1'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Başla'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Başla'));
    expect(find.text('12 yeni kelime seni bekliyor.'), findsOneWidget);

    await tap(t, find.text('Kelimelere başla'));
    final word = s.nextCard()!.id;
    await tap(t, find.text('Cevabı göster'));
    expect(find.text(s.words[word]!.meaning), findsOneWidget);
    await tap(t, find.text('Kolay'));
    expect(s.cards[word]!.interval, 4);
    await tap(t, find.byTooltip('Son cevabı geri al'));
    expect(s.cards, isEmpty);
  });

  testWidgets('oturan kelime yazdırılır', (t) async {
    phone(t);
    final s = await store(t);
    s.cards['achieve'] = CardState(
      id: 'achieve',
      introduced: DateTime(2026, 12),
      due: now,
      step: -1,
      interval: 12,
      reps: 5,
      history: [DateTime(2026, 12, 20)],
    );
    await t.pumpWidget(AralikApp(store: s));
    await t.pumpAndSettle();
    await tap(t, find.text('Kelimelere başla'));
    expect(find.text('başarmak, elde etmek'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Achieve');
    await tap(t, find.text('Kontrol et'));
    expect(find.text('Doğru yazdın.'), findsOneWidget);
  });

  testWidgets('kelime ve hata eklenir', (t) async {
    phone(t);
    final s = await store(t);
    await t.pumpWidget(AralikApp(store: s));
    await t.pumpAndSettle();
    await tap(t, find.text('Kelimeler'));
    await tap(t, find.text('Kelime ekle'));
    final f = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    await t.enterText(f.at(0), 'deploy');
    await t.enterText(f.at(1), 'yayına almak');
    await t.enterText(f.at(2), 'We deployed it.');
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Kaydet'));
    await tap(t, find.text('Kaydet'));
    expect(s.newQueue.first.text, 'deploy');
  });

  testWidgets('ekranlar dar ve büyük yazılı telefonda taşmaz', (t) async {
    phone(t);
    final s = await store(t);
    await t.runAsync(() async {
      await s.answer(s.nextCard()!, Rating.easy);
      await s.saveError(
        wrong: 'I am agree with you',
        right: 'I agree with you',
        topic: 'Fiil kalıpları',
      );
      await s.saveWriting(prompt: writingTopics.first, text: 'Hello there.');
      await s.addMinutes(BlockId.listen, 40);
    });
    final pages = <Widget>[
      const SettingsScreen(),
      const ResourcesScreen(),
      const AboutScreen(),
      const PlacementScreen(),
      const WeeklyCheckScreen(),
      const ErrorQuizScreen(block: BlockId.errors),
      const WritingScreen(),
      BlockTimerScreen(block: blocksFor(1, 120)[1]),
      const ProgressScreen(),
      const NotebookScreen(),
    ];
    for (final b in Brightness.values) {
      for (final page in pages) {
        await t.pumpWidget(
          StoreScope(
            store: s,
            child: MaterialApp(
              key: UniqueKey(),
              theme: buildTheme(b),
              builder: (c, child) => MediaQuery(
                data: MediaQuery.of(c)
                    .copyWith(textScaler: const TextScaler.linear(1.3)),
                child: child!,
              ),
              home: page,
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull, reason: '$page');
      }
    }
    await t.pumpWidget(const SizedBox());
    expect(SpeakMode.fourThreeTwo.rounds, [240, 180, 120]);
  });

  testWidgets('seviye testi: hiç bilmeyen sıfırdan başlar', (t) async {
    phone(t);
    final s = await store(t, ready: false);
    await t.pumpWidget(AralikApp(store: s));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Kısa seviye testini çöz'));
    await tap(t, find.text('Kısa seviye testini çöz'));
    for (var i = 0; i < perLevel; i++) {
      await t.ensureVisible(find.text('Bilmiyorum'));
      await t.pumpAndSettle();
      await tap(t, find.text('Bilmiyorum'));
    }
    expect(find.text('Sana uygun aşama 0 → A1'), findsOneWidget);
    await tap(t, find.text('Bu aşamayı seç'));
    expect(find.text(stages[0].hint), findsOneWidget);
    expect(stageForPassed(3), 3);
    expect(stageForPassed(5), 5);
  });
}

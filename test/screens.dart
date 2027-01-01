import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:kelime/main.dart';
import 'package:kelime/store.dart';
import 'package:material_ui/material_ui.dart';

/// Küçük ekran ve büyük yazıda taşma olmadan bütün ekranlar açılır.
void screensTest(Size size, double scale) {
  {
    testWidgets('ekranlar $size x$scale', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final dir = Directory.systemTemp.createTempSync('kelime');
      final s = Store(clock: () => DateTime(2027, 1, 4, 10));
      await t.runAsync(() async {
        Hive.init(dir.path);
        await s.open();
      });
      await t.pumpWidget(App(store: s));
      await t.pumpAndSettle();
      await t.tap(find.text('Defteri aç'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kartlara başla'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cevabı göster'));
      await t.pumpAndSettle();
      await t.tap(find.text('Bildim'));
      await t.pumpAndSettle();
      expect(s.todayRec['new'], 1);
      await t.tap(find.text('Biliyorum, geç'));
      await t.pumpAndSettle();
      expect(s.count(WordStatus.known), 1);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      for (final tab in ['Kelimeler', 'Hatalar', 'İlerleme', 'Rehber', 'Bugün']) {
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip('Ayarlar'));
      await t.pumpAndSettle();
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Konuşma ve yazma'), 200, scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Konuşma ve yazma'));
      await t.pumpAndSettle();
      await t.tap(find.text('4/3/2 sayacını başlat'));
      await t.pumpAndSettle();
      await t.tap(find.text('Bitir ve kaydet'));
      await t.pumpAndSettle();
      expect(s.isDone('output'), isTrue);
      expect(s.week().speaking, 1);
      await t.pumpWidget(const SizedBox());
    });
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../notify.dart';
import '../plan.dart';
import '../store.dart';
import 'kit.dart';
import 'words.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), t = Theme.of(context).textTheme;
    Widget toggle(String title, String sub, bool v, void Function(bool) f) =>
        LineRow(onTap: () => f(!v), trailing: Switch(value: v, onChanged: f), child: TwoLines(title, sub));
    final time = '${(s.reminderMinute ~/ 60).toString().padLeft(2, '0')}.${(s.reminderMinute % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(children: [
        const SectionTitle('Plan'),
        LineRow(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Aşama', style: t.titleMedium), const SizedBox(height: 8), const StageChips(),
          ])),
        LineRow(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Günlük süre', style: t.titleMedium), const SizedBox(height: 8), const HourChips(),
          ])),
        const SectionTitle('Kartlar'),
        LineRow(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Günde ${s.newPerDay} yeni kart', style: t.titleMedium),
            Slider(value: s.newPerDay.toDouble(), min: 5, max: 20, divisions: 15, label: '${s.newPerDay}', onChanged: (v) => s.set({'newPerDay': v.round()})),
            Text('Plan 10–20 arası öneriyor. Fazlası birkaç hafta sonra tekrar yükünü kaldırılamaz hale getirir.', style: t.bodyMedium),
          ])),
        LineRow(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TwoLines('Yeni kelimelerin seviyesi', 'Sırada ${s.freshWords.length} kelime var'), const SizedBox(height: 8), const LevelChips(),
          ])),
        toggle('Öğrenilen kartlarda boşluk doldur', 'Cümlede kelimenin yeri boş gelir, İngilizcesini sen hatırlarsın', s.cloze, (v) => s.set({'cloze': v})),
        toggle('Cevabı açınca cümleyi oku', 'Telefonun konuşma motorunu kullanır', s.autoSpeak, (v) => s.set({'autoSpeak': v})),
        toggle('İngiliz aksanı', 'Kapalıyken Amerikan aksanı', s.british, (v) => s.set({'british': v})),
        const SectionTitle('Hatırlatma'),
        toggle('Her gün hatırlat', s.reminder ? 'Her gün saat $time' : 'Kapalı', s.reminder, (v) async {
          if (v && !await Notify.askPermission()) {
            if (context.mounted) toast(context, 'Bildirim izni kapalı. Telefonun ayarlarından Kelime Defteri’ne izin ver.');
            return;
          }
          s.set({'reminder': v});
          await Notify.daily(v, s.reminderMinute);
        }),
        if (s.reminder)
          LineRow(
            trailing: Text(time, style: t.titleMedium),
            onTap: () async {
              final p = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.reminderMinute ~/ 60, minute: s.reminderMinute % 60));
              if (p == null) return;
              s.set({'reminderMinute': p.hour * 60 + p.minute});
              await Notify.daily(true, s.reminderMinute);
            },
            child: const TwoLines('Hatırlatma saati', '')),
        const SectionTitle('Görünüm'),
        LineRow(
          child: Wrap(spacing: 8, children: [
            for (final (v, l) in [('system', 'Telefona uy'), ('light', 'Açık'), ('dark', 'Koyu')])
              ChoiceChip(label: Text(l), selected: s.themeMode == v, onSelected: (_) => s.set({'theme': v})),
          ])),
        const SectionTitle('Yedek ve diğer cihazların'),
        LineRow(
          onTap: () => _export(context, s), trailing: const Icon(Icons.ios_share),
          child: const TwoLines('Yedeği paylaş', 'Dosyayı diğer telefonuna ya da bulut diskine gönder')),
        LineRow(
          onTap: () => importBackup(context, s), trailing: const Icon(Icons.file_open_outlined),
          child: const TwoLines('Yedeği aç ve birleştir', 'Bu cihazdaki kayıtlar silinmez; her kartta en son çalışılan hali kalır')),
        const LineRow(rule: false, child: SizedBox(height: 40)),
      ]),
    );
  }

  Future<void> _export(BuildContext context, Store s) async {
    final name = 'kelime-defteri-${s.todayKey}.json', bytes = Uint8List.fromList(utf8.encode(s.exportJson()));
    try {
      if (kIsWeb) {
        await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: 'application/json');
        return;
      }
      final f = File('${(await getTemporaryDirectory()).path}/$name');
      await f.writeAsBytes(bytes);
      final box = context.mounted ? context.findRenderObject() as RenderBox? : null;
      await SharePlus.instance.share(ShareParams(
        files: [XFile(f.path, mimeType: 'application/json')],
        // iPad paylaşım penceresini bir noktaya bağlamak ister.
        sharePositionOrigin: box == null ? null : Rect.fromCenter(center: box.size.center(Offset.zero), width: 1, height: 1),
      ));
    } catch (_) {
      if (context.mounted) toast(context, 'Yedek paylaşılamadı. Telefonda boş yer olduğunu kontrol edip yeniden dene.');
    }
  }
}

Future<void> importBackup(BuildContext context, Store s) async {
  try {
    final f = await FilePicker.pickFiles(type: FileType.any);
    if (f.isEmpty) return;
    await s.importJson(utf8.decode(await f.first.readAsBytes()));
    await Notify.daily(s.reminder, s.reminderMinute);
    if (context.mounted) toast(context, 'Yedek birleştirildi');
  } catch (_) {
    if (context.mounted) toast(context, 'Bu dosya açılamadı. “kelime-defteri” ile başlayan yedek dosyasını seç.');
  }
}

class StageChips extends StatelessWidget {
  const StageChips({super.key});
  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Wrap(spacing: 8, children: [
      for (final (i, st) in stages.indexed) ChoiceChip(label: Text(st.name), selected: i == s.stageIndex, onSelected: (_) => s.chooseStage(i)),
    ]);
  }
}

class HourChips extends StatelessWidget {
  const HourChips({super.key});
  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Wrap(spacing: 8, children: [
      for (final h in [1, 2]) ChoiceChip(label: Text('Günde $h saat'), selected: s.hours == h, onSelected: (_) => s.set({'hours': h, 'newPerDay': h == 1 ? 12 : 18})),
    ]);
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), t = Theme.of(context).textTheme;
    return Scaffold(
      body: Column(children: [
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: [
            Container(
              color: k.cover,
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 36, 20, 32),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 22),
                  decoration: BoxDecoration(border: Border.all(color: const Color(0xFF1F4690), width: 1.5), borderRadius: BorderRadius.circular(7)),
                  child: const Column(children: [
                    Text('Kelime Defteri', style: TextStyle(fontFamily: 'Andika', fontSize: 32, fontWeight: FontWeight.w700, color: Color(0xFF1F4690), height: 1.3)),
                    Text('İngilizce planın için kartlar, günlük rutin ve hata defteri', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Color(0xFF14213D), height: 1.4)),
                  ]),
                ),
              ),
            ),
            LineRow(
              pad: 18,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Hangi aşamadasın?', style: t.titleLarge),
                const SizedBox(height: 4),
                Text('B1’sen “B1 → B2” aşamasından başlarsın.', style: t.bodyMedium),
                const SizedBox(height: 12),
                const StageChips(),
              ]),
            ),
            LineRow(
              onTap: () => openUrl(context, 'https://www.efset.org/cefr/'),
              trailing: const Icon(Icons.open_in_new, size: 20),
              child: const TwoLines('Emin değil misin?', 'Ücretsiz EF SET 50 testini çöz. Aşamanı sonra da değiştirebilirsin.')),
            LineRow(
              pad: 18,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Günde ne kadar?', style: t.titleLarge),
                const SizedBox(height: 12),
                const HourChips(),
                const SizedBox(height: 4),
                Text('Her gün az ama aksatmadan, haftada bir uzun çalışmaktan iyidir.', style: t.bodyMedium),
              ]),
            ),
            LineRow(
              onTap: () => importBackup(context, s), trailing: const Icon(Icons.file_open_outlined),
              child: const TwoLines('Yedeğim var', 'Diğer telefonundaki defterle devam et')),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(width: double.infinity, child: FilledButton(onPressed: () => s.set({'onboarded': true}), child: const Text('Defteri aç')))),
        ),
      ]),
    );
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/plan.dart';
import '../core/services.dart';
import '../core/srs.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'about.dart';
import 'onboarding.dart';

Future<void> importBackup(BuildContext context) async {
  final s = context.storeRead;
  try {
    // Bazı dosya uygulamaları .json türünü tanımadığı için tür kısıtlanmaz.
    final f = await FilePicker.pickFile();
    if (f == null) return;
    await s.importJson(utf8.decode(await f.readAsBytes()));
    if (context.mounted) {
      context.toast('Yedek bu cihazdaki kayıtlarla birleştirildi.');
    }
  } on FormatException {
    if (context.mounted) context.toast('Bu dosya bir Kelime Defteri yedeği değil.');
  } catch (_) {
    if (context.mounted) {
      context.toast(
        'Dosya okunamadı. Başka bir konuma kopyalayıp yeniden dene.',
      );
    }
  }
}

Future<void> exportBackup(BuildContext context) async {
  final s = context.storeRead;
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    final f = File(
      p.join(
        (await getTemporaryDirectory()).path,
        'kelime-defteri-yedek-${dayKey(s.now())}.json',
      ),
    );
    await f.writeAsString(s.exportJson());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: 'application/json')],
        sharePositionOrigin: origin,
      ),
    );
  } catch (_) {
    if (context.mounted) context.toast('Yedek paylaşılamadı.');
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final t = context.text;
    final at = s.reminderMinute;
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          const SectionTitle('Plan'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Aşama', style: t.titleSmall),
                StagePicker(
                  value: s.stageIndex,
                  onChanged: (v) => s.setting('stage', v),
                ),
                const SizedBox(height: 14),
                MinutesPicker(
                  value: s.dailyMinutes,
                  onChanged: (v) => s.setting('minutes', v),
                ),
              ],
            ),
          ),
          const SectionTitle('Kelime kartları'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Günde ${s.newPerDay} yeni kelime', style: t.titleSmall),
                Slider(
                  value: s.newPerDay.toDouble().clamp(0, 20),
                  max: 20,
                  divisions: 20,
                  label: '${s.newPerDay}',
                  onChanged: (v) => s.setting('newPerDay', v.round()),
                ),
                Text(
                  '10–20 arası önerilir. Fazlası birkaç hafta sonra tekrar yükünü kaldırılamaz hale getirir.',
                  style: t.bodySmall,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cevapta cümleyi oku'),
                  value: s.autoSpeak,
                  onChanged: (v) => s.setting('autoSpeak', v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Oturan kelimeleri yazdır'),
                  subtitle: const Text(
                    'Aralığı 7 günü geçen kelimede anlamı görür, kelimeyi yazarsın',
                  ),
                  value: s.typeMature,
                  onChanged: (v) => s.setting('typeMature', v),
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'en-GB', label: Text('İngiliz sesi')),
                    ButtonSegment(value: 'en-US', label: Text('Amerikan sesi')),
                  ],
                  selected: {s.accent},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) {
                    s.setting('accent', v.first);
                    Speech.say('This is how I sound.', v.first);
                  },
                ),
              ],
            ),
          ),
          const SectionTitle('Hatırlatma'),
          Panel(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Her gün hatırlat'),
                  value: s.reminderOn,
                  onChanged: (v) => _reminder(context, v, at),
                ),
                if (s.reminderOn)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Saat'),
                    trailing: Text(
                      '${(at ~/ 60).toString().padLeft(2, '0')}:${(at % 60).toString().padLeft(2, '0')}',
                      style: t.titleMedium,
                    ),
                    onTap: () async {
                      final v = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(hour: at ~/ 60, minute: at % 60),
                      );
                      if (v != null && context.mounted) {
                        await _reminder(context, true, v.hour * 60 + v.minute);
                      }
                    },
                  ),
              ],
            ),
          ),
          const SectionTitle('Yedek ve diğer cihazlar'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Kayıtların yalnızca bu cihazda durur. Başka bir cihaza geçerken yedeği paylaş, orada “Yedek yükle” de. Kayıtlar silinmez, birleşir. Ses kayıtları yedeğe girmez.',
                  style: t.bodyMedium,
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (c) => FilledButton(
                    onPressed: () => exportBackup(c),
                    child: const Text('Yedeği paylaş'),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => importBackup(context),
                  child: const Text('Yedek yükle'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => context.push(const AboutScreen()),
            child: const Text('Gizlilik ve lisanslar'),
          ),
        ],
      ),
    );
  }

  Future<void> _reminder(BuildContext context, bool on, int at) async {
    final s = context.storeRead;
    try {
      if (on) {
        if (!await Reminder.enable(at)) {
          if (context.mounted) {
            context.toast(
              'Bildirim izni kapalı. Telefonun ayarlarından Kelime Defteri’ne izin ver.',
            );
          }
          return;
        }
        await s.setting('reminderAt', at);
      } else {
        await Reminder.disable();
      }
      await s.setting('reminder', on);
    } catch (_) {
      if (context.mounted) context.toast('Hatırlatma ayarlanamadı.');
    }
  }
}

class ResourcesScreen extends StatelessWidget {
  const ResourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final t = context.text;
    return Scaffold(
      appBar: AppBar(title: const Text('Kaynaklar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          Text(
            'Her beceriden bir kaynak seç ve en az 8 hafta onunla devam et.',
            style: t.bodyMedium,
          ),
          for (final k in Skill.values) ...[
            SectionTitle(k.label),
            for (final r in resources.where((r) => r.skill == k)) ...[
              _tile(context, s, r),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, AppStore s, Resource r) {
    final t = context.text;
    final pickable = switch (r.skill) {
      Skill.test || Skill.words => false,
      _ => true,
    };
    final picked = s.picked(r.skill)?.id == r.id;
    final left = s.pickDaysLeft(r.skill);
    return Panel(
      onTap: () => context.open(r.url),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.name, style: t.titleMedium),
                Text(r.what, style: t.bodyMedium),
                Text('${r.level}, ${r.cost}', style: t.bodySmall),
                if (picked)
                  Text(
                    left > 0
                        ? 'Seçtiğin kaynak, ${(left / 7).ceil()} hafta daha devam et'
                        : '8 hafta doldu, istersen değiştir',
                    style: t.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),
          if (pickable)
            IconButton(
              tooltip: picked ? 'Seçili' : 'Bunu seç',
              icon: Icon(
                picked ? Icons.bookmark : Icons.bookmark_border,
                color: Theme.of(context).colorScheme.primary,
              ),
              onPressed: picked
                  ? null
                  : () async {
                      final old = s.picked(r.skill);
                      if (old != null &&
                          left > 0 &&
                          !await context.confirm(
                            '${old.name} yerine bunu seç?',
                            'Aynı kaynakla en az 8 hafta kalman önerilir. ${(left / 7).ceil()} hafta kaldı.',
                            'Değiştir',
                          )) {
                        return;
                      }
                      await s.pick(r);
                    },
            ),
        ],
      ),
    );
  }
}

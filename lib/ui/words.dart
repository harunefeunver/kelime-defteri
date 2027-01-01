import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../plan.dart';
import '../store.dart';
import 'kit.dart';

enum _Filter { all, learning, learned, mine, pending, fresh }

const _filterNames = {
  _Filter.all: 'Hepsi', _Filter.learning: 'Öğreniliyor', _Filter.learned: 'Öğrenildi',
  _Filter.mine: 'Eklediklerim', _Filter.pending: 'Bir kez görülen', _Filter.fresh: 'Yeni',
};

class WordsScreen extends StatefulWidget {
  const WordsScreen({super.key});
  @override
  State<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends State<WordsScreen> {
  _Filter _f = _Filter.all;
  String _q = '';

  bool _match(Word w) => switch (_f) {
        _Filter.all => true,
        _Filter.learning => w.status == WordStatus.learning,
        _Filter.learned => w.status == WordStatus.learned || w.status == WordStatus.known,
        _Filter.mine => w.mine,
        _Filter.pending => w.status == WordStatus.pending,
        _Filter.fresh => w.status == WordStatus.fresh,
      };

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), q = _q.toLowerCase();
    final list = s.words.values
        .where((w) => _match(w) && (q.isEmpty || w.id.toLowerCase().contains(q) || w.meaning.toLowerCase().contains(q)))
        .toList()
      ..sort((a, b) => a.id.toLowerCase().compareTo(b.id.toLowerCase()));
    return Scaffold(
      appBar: AppBar(title: const Text('Kelimeler'), actions: [
        TextButton(onPressed: () => showImport(context), child: const Text('Toplu ekle')),
        const SizedBox(width: 8),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'word', backgroundColor: k.cover, foregroundColor: k.onCover,
        onPressed: () => showAddWord(context, prefill: list.isEmpty ? _q : ''), icon: const Icon(Icons.add), label: const Text('Kelime ekle')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(hintText: 'İngilizce ya da Türkçe ara', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v.trim()),
          ),
        ),
        SizedBox(
          height: 60,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
            for (final f in _Filter.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(label: Text(_filterNames[f]!), selected: _f == f, onSelected: (_) => setState(() => _f = f)),
              ),
          ]),
        ),
        Divider(height: 1, color: k.line),
        Expanded(
          child: list.isEmpty
              ? RuledPaper(
                  child: SizedBox.expand(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(gutter + 20, 32, 20, 0),
                      child: Text(
                        q.isNotEmpty
                            ? '“$_q” defterde yok. Kelime ekle düğmesiyle yazabilirsin.'
                            : switch (_f) {
                                _Filter.pending =>
                                  'Okurken ilk kez gördüğün kelimeyi “Bir kez gördüm” diye kaydet. İkinci kez karşına çıkınca karta dönüşür.',
                                _Filter.mine => 'Kendi bulduğun kelimeler burada durur.',
                                _ => 'Burada henüz kelime yok. Kartlara başlayınca dolacak.',
                              },
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: list.length,
                  itemBuilder: (c, i) {
                    final w = list[i];
                    return LineRow(
                      pad: 10,
                      onTap: () => showWord(context, w),
                      mark: Text(w.mine ? 'Ben' : w.level, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: k.pencil)),
                      trailing: w.status == WordStatus.pending
                          ? TextButton(
                              onPressed: () {
                                s.promote(w);
                                toast(context, '“${w.id}” karta eklendi');
                              },
                              child: const Text('Yine gördüm'))
                          : StatusMark(w.status),
                      child: TwoLines(w.id, w.meaning, english: true),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

String statusName(WordStatus s) => switch (s) {
      WordStatus.fresh => 'Yeni', WordStatus.learning => 'Öğreniliyor', WordStatus.learned => 'Öğrenildi',
      WordStatus.known => 'Biliyordum', WordStatus.pending => 'Bir kez görüldü',
    };

class StatusMark extends StatelessWidget {
  const StatusMark(this.status, {super.key});
  final WordStatus status;
  @override
  Widget build(BuildContext context) {
    final k = Notebook.of(context);
    final (icon, color) = switch (status) {
      WordStatus.learning => (Icons.autorenew, k.amber),
      WordStatus.learned || WordStatus.known => (Icons.check, k.green),
      _ => (null, k.pencil),
    };
    return icon == null ? const SizedBox.shrink() : Icon(icon, color: color, size: 22, semanticLabel: statusName(status));
  }
}

const _pos = {'i': 'isim', 'f': 'fiil', 's': 'sıfat', 'z': 'zarf', 'b': 'bağlaç', 'e': 'edat', 'k': 'kalıp'};

Future<void> showWord(BuildContext context, Word word) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) {
        final s = StoreScope.of(c), k = Notebook.of(c), t = Theme.of(c).textTheme;
        final w = s.words[word.id] ?? word, st = w.status, card = w.card;
        String info() {
          if (card == null || st == WordStatus.known) return statusName(st);
          final d = daysBetween(s.today, studyDay(card.due.toLocal()));
          return '${statusName(st)}. Sonraki tekrar: ${d <= 0 ? 'bugün' : d == 1 ? 'yarın' : '$d gün sonra'}.';
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(w.id, style: TextStyle(fontFamily: 'Andika', fontSize: 30, fontWeight: FontWeight.w700, color: k.ink))),
              IconButton.outlined(
                  tooltip: 'Seslendir', onPressed: () => Speaker.say(w.id, british: s.british), icon: const Icon(Icons.volume_up_outlined)),
            ]),
            if (w.ipa.isNotEmpty || _pos[w.pos] != null)
              Text([if (w.ipa.isNotEmpty) '/${w.ipa}/', ?_pos[w.pos]].join('   '),
                  style: TextStyle(fontFamily: 'Andika', fontSize: 16, color: k.pencil)),
            const SizedBox(height: 8),
            Text(w.meaning, style: t.titleLarge!.copyWith(color: k.blue)),
            if (w.sentence.isNotEmpty) ...[const SizedBox(height: 12), SentenceText(w, size: 19)],
            const SizedBox(height: 12),
            Text(info(), style: t.bodyMedium),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(
                onPressed: () => openUrl(c, 'https://youglish.com/pronounce/${Uri.encodeComponent(w.id)}/english'),
                child: const Text('YouGlish’te dinle')),
              if (st == WordStatus.pending)
                OutlinedButton(onPressed: () => s.promote(w), child: const Text('Karta ekle'))
              else if (st == WordStatus.known)
                OutlinedButton(onPressed: () => s.markKnown(w, false), child: const Text('Yeniden çalış'))
              else
                OutlinedButton(onPressed: () => s.markKnown(w, true), child: const Text('Biliyorum, çalışma')),
              if (w.mine) ...[
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(c);
                    showAddWord(context, edit: w);
                  },
                  child: const Text('Düzenle')),
                OutlinedButton(
                  onPressed: () async {
                    if (!await confirm(c, '“${w.id}” silinsin mi?', 'Kart ve tekrar geçmişi silinir.', 'Sil')) return;
                    if (c.mounted) Navigator.pop(c);
                    s.deleteWord(w);
                  },
                  child: const Text('Sil')),
              ],
            ]),
          ]),
        );
      },
    );

Future<void> showAddWord(BuildContext context, {String prefill = '', String sentence = '', Word? edit}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddWord(prefill: prefill, sentence: sentence, edit: edit),
    );

class _AddWord extends StatefulWidget {
  const _AddWord({required this.prefill, required this.sentence, this.edit});
  final String prefill, sentence;
  final Word? edit;
  @override
  State<_AddWord> createState() => _AddWordState();
}

class _AddWordState extends State<_AddWord> {
  late final _w = TextEditingController(text: widget.edit?.id ?? widget.prefill);
  late final _m = TextEditingController(text: widget.edit?.meaning ?? '');
  late final _s = TextEditingController(text: widget.edit?.plainSentence ?? widget.sentence);
  String? _error;

  @override
  void dispose() {
    _w.dispose();
    _m.dispose();
    _s.dispose();
    super.dispose();
  }

  void _save({required bool pending}) {
    final s = StoreScope.read(context), id = _w.text.trim();
    if (id.isEmpty) return setState(() => _error = 'İngilizce kelimeyi yaz.');
    final old = s.find(id);
    if (widget.edit == null && old != null) {
      if (old.status != WordStatus.pending) {
        return setState(() => _error = '“${old.id}” zaten defterde: ${old.meaning}');
      }
      s.addWord(old.id, _m.text.trim().isEmpty ? old.meaning : _m.text, _s.text.trim().isEmpty ? old.sentence : _s.text);
      if (s.words[old.id]!.meaning.isEmpty) {
        s.addWord(old.id, '', _s.text.trim().isEmpty ? old.sentence : _s.text, pending: true);
        return setState(() => _error = 'Bu kelimeyi ikinci kez gördün. Karta eklemek için anlamını yaz.');
      }
      Navigator.pop(context);
      return toast(context, '“${old.id}” ikinci kez göründü, karta eklendi');
    }
    if (!pending && _m.text.trim().isEmpty) return setState(() => _error = 'Kart için Türkçe anlamını da yaz.');
    s.addWord(widget.edit?.id ?? id, _m.text, _s.text, pending: pending);
    Navigator.pop(context);
    toast(context, pending ? '“$id” bir kez görülenlere eklendi' : '“$id” kaydedildi');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme, edit = widget.edit != null;
    const en = TextStyle(fontFamily: 'Andika', fontSize: 18);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(edit ? 'Kelimeyi düzenle' : 'Kelime ekle', style: t.titleLarge),
        const SizedBox(height: 8),
        TextField(controller: _w, enabled: !edit, autofocus: !edit && widget.sentence.isEmpty, autocorrect: false, style: en,
            decoration: InputDecoration(labelText: 'İngilizce kelime', errorText: _error, errorMaxLines: 3)),
        const SizedBox(height: 8),
        TextField(controller: _m, decoration: const InputDecoration(labelText: 'Türkçe anlamı')),
        const SizedBox(height: 8),
        TextField(controller: _s, autocorrect: false, style: en, minLines: 1, maxLines: 3,
            decoration: const InputDecoration(labelText: 'İçinde geçtiği cümle', helperText: 'Kartın ön yüzünde bu cümle görünür.')),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => _save(pending: edit && widget.edit!.status == WordStatus.pending),
          child: Text(edit ? 'Kaydet' : 'Karta ekle')),
        if (!edit) ...[
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => _save(pending: true), child: const Text('Bir kez gördüm, beklesin')),
        ],
      ]),
    );
  }
}

Future<void> showImport(BuildContext context) => showModalBottomSheet<void>(
    context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _Import());

class _Import extends StatefulWidget {
  const _Import();
  @override
  State<_Import> createState() => _ImportState();
}

class _ImportState extends State<_Import> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('Toplu kelime ekle', style: t.titleLarge),
        const SizedBox(height: 8),
        Text('Her satıra bir kelime yaz: kelime; anlam; cümle. Anki’den metin olarak dışa aktarılan dosyalar da olur.', style: t.bodyMedium),
        const SizedBox(height: 12),
        TextField(
          controller: _c, minLines: 5, maxLines: 10, autocorrect: false, style: const TextStyle(fontFamily: 'Andika', fontSize: 16),
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'deadline; son teslim tarihi; The deadline is Friday.')),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () async {
            try {
              final f = await FilePicker.pickFiles(type: FileType.any);
              if (f.isEmpty) return;
              _c.text = utf8.decode(await f.first.readAsBytes());
            } catch (_) {
              if (context.mounted) toast(context, 'Dosya okunamadı. UTF-8 metin ya da CSV dosyası seç.');
            }
          },
          child: const Text('Dosya seç')),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () {
            final (ok, skip) = StoreScope.read(context).importLines(_c.text);
            Navigator.pop(context);
            toast(context, '$ok kelime eklendi${skip > 0 ? ', $skip satır atlandı (eksik ya da zaten var)' : ''}');
          },
          child: const Text('Kelimeleri ekle')),
      ]),
    );
  }
}

/// Seviye seçimi ayarlarda ve kurulumda ortak.
class LevelChips extends StatelessWidget {
  const LevelChips({super.key});
  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Wrap(spacing: 8, children: [
      for (final l in cefr)
        FilterChip(
          label: Text(l),
          selected: s.levels.contains(l),
          onSelected: (on) => s.set({'levels': on ? [...s.levels, l] : ([...s.levels]..remove(l))}),
        ),
    ]);
  }
}

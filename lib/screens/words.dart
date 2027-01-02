import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../core/services.dart';
import '../core/srs.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';

enum _Filter {
  all('Hepsi'),
  studying('Öğreniyorum'),
  mature('Kalıcı'),
  waiting('Bekleyen'),
  known('Biliyorum'),
  mine('Eklediklerim');

  const _Filter(this.label);
  final String label;
}

class WordsScreen extends StatefulWidget {
  const WordsScreen({super.key});
  @override
  State<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends State<WordsScreen> {
  var _query = '';
  var _filter = _Filter.all;
  String? _level;

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final q = _query.trim().toLowerCase();
    final list =
        s.words.values.where((w) {
          if (_level != null && w.level != _level) return false;
          if (q.isNotEmpty &&
              !w.text.toLowerCase().contains(q) &&
              !w.meaning.toLowerCase().contains(q)) {
            return false;
          }
          final c = s.cards[w.id];
          return switch (_filter) {
            _Filter.all => true,
            _Filter.studying => c != null && !c.mature,
            _Filter.mature => c?.mature ?? false,
            _Filter.waiting => w.waiting,
            _Filter.known => s.isKnown(w.id),
            _Filter.mine => w.custom,
          };
        }).toList()..sort(
          (a, b) => a.text.toLowerCase().compareTo(b.text.toLowerCase()),
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelimeler'),
        actions: [
          IconButton(
            tooltip: 'Toplu ekle',
            icon: const Icon(Icons.playlist_add),
            onPressed: () => context.sheet(const ImportSheet()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Chalk.yellow,
        foregroundColor: Chalk.ink,
        onPressed: () => context.sheet(const WordSheet()),
        icon: const Icon(Icons.add),
        label: const Text('Kelime ekle'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'İngilizce ya da Türkçe ara',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              autocorrect: false,
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in _Filter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
                for (final l in levels)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(l),
                      selected: _level == l,
                      showCheckmark: false,
                      onSelected: (v) => setState(() => _level = v ? l : null),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: EmptyNote(
                      'Burada kelime yok',
                      _filter == _Filter.waiting
                          ? 'İlk kez gördüğün kelimeyi eklerken “İlk kez gördüm” seçersen burada bekler. İkinci kez karşına çıkınca karta çevirirsin.'
                          : 'Aramayı ya da filtreyi değiştir, ya da yeni bir kelime ekle.',
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: list.length + 1,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, i) => i == 0
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              '${list.length} kelime',
                              style: context.text.bodySmall,
                            ),
                          )
                        : _WordRow(list[i - 1]),
                  ),
          ),
        ],
      ),
    );
  }
}

String wordStatus(AppStore s, Word w) {
  if (w.waiting) return 'Bekliyor';
  if (s.isKnown(w.id)) return 'Biliyorum';
  final c = s.cards[w.id];
  if (c == null) return s.isPriority(w.id) ? 'Sırada' : '';
  if (c.learning) return 'Öğreniliyor';
  final d = daysBetween(s.now(), c.due);
  return d <= 0 ? 'Bugün' : '${Srs.daysLabel(d)} sonra';
}

class _WordRow extends StatelessWidget {
  const _WordRow(this.w);
  final Word w;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.sheet(WordDetail(w.id)),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  w.text,
                  style: reading(
                    18,
                    color: context.pal.ink,
                    weight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                Text(w.meaning, style: context.text.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(w.level, style: context.text.labelMedium),
              Text(wordStatus(context.store, w), style: context.text.bodySmall),
            ],
          ),
        ],
      ),
    ),
  );
}

class WordDetail extends StatelessWidget {
  const WordDetail(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final w = s.words[id];
    if (w == null) return const SizedBox.shrink();
    final c = s.cards[id];
    final t = context.text;
    final known = s.isKnown(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                w.text,
                style: reading(
                  30,
                  color: context.pal.ink,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Kelimeyi dinle',
              icon: const Icon(Icons.volume_up),
              onPressed: () => Speech.say(w.text, s.accent),
            ),
          ],
        ),
        if (w.ipa.isNotEmpty)
          Text('/${w.ipa}/', style: reading(17, color: context.pal.muted)),
        const SizedBox(height: 6),
        Text(w.meaning, style: t.titleMedium),
        if (w.sentence.isNotEmpty) ...[
          const SizedBox(height: 14),
          SentenceText(
            w,
            size: 19,
            color: context.pal.ink,
            accent: Theme.of(context).colorScheme.primary,
          ),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Speech.say(w.plain, s.accent),
            icon: const Icon(Icons.volume_up, size: 20),
            label: const Text('Cümleyi dinle'),
          ),
        ],
        const SizedBox(height: 14),
        if (c != null) ...[
          SpacingLine(
            card: c,
            now: s.now(),
            color: context.pal.ink,
            accent: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 4),
          Text(
            '${c.reps} kez soruldu, ${c.lapses} kez unuttun.',
            style: t.bodySmall,
          ),
          const SizedBox(height: 14),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (w.waiting)
              FilledButton(
                onPressed: () => s.saveWord(
                  id: w.id,
                  text: w.text,
                  meaning: w.meaning,
                  sentence: w.sentence,
                ),
                child: const Text('Yine gördüm, karta çevir'),
              )
            else if (c == null && !s.isPriority(id))
              FilledButton(
                onPressed: () {
                  s.learnNow(id);
                  context.toast('Sıradaki yeni kelimelere eklendi.');
                },
                child: const Text('Bunu öğren'),
              ),
            if (!w.waiting)
              OutlinedButton(
                onPressed: () => s.markKnown(id, !known),
                child: Text(known ? 'Bilmiyorum' : 'Zaten biliyorum'),
              ),
            OutlinedButton(
              onPressed: () => context.open(
                Uri.https(
                  'youglish.com',
                  '/pronounce/${w.text}/english',
                ).toString(),
              ),
              child: const Text('YouGlish’te duy'),
            ),
            if (w.custom) ...[
              OutlinedButton(
                onPressed: () => context.sheet(WordSheet(word: w)),
                child: const Text('Düzenle'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.pal.danger,
                ),
                onPressed: () async {
                  final ok = await context.confirm(
                    '“${w.text}” silinsin mi?',
                    'Kelime ve tekrar geçmişi silinir.',
                    'Sil',
                  );
                  if (!ok || !context.mounted) return;
                  Navigator.pop(context);
                  await s.deleteWord(id);
                },
                child: const Text('Sil'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Kelime ekleme ve düzenleme.
class WordSheet extends StatefulWidget {
  const WordSheet({super.key, this.word});
  final Word? word;
  @override
  State<WordSheet> createState() => _WordSheetState();
}

class _WordSheetState extends State<WordSheet> {
  late final _text = TextEditingController(text: widget.word?.text);
  late final _meaning = TextEditingController(text: widget.word?.meaning);
  late final _sentence = TextEditingController(text: widget.word?.plain);
  late var _first = widget.word?.waiting ?? false;

  @override
  void dispose() {
    _text.dispose();
    _meaning.dispose();
    _sentence.dispose();
    super.dispose();
  }

  Word? get _same {
    final f = context.storeRead.findWord(_text.text);
    return f?.id == widget.word?.id ? null : f;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final t = context.text;
    final same = _same;
    final ready =
        _text.text.trim().isNotEmpty &&
        _meaning.text.trim().isNotEmpty &&
        same == null;
    final noMatch =
        _sentence.text.trim().isNotEmpty &&
        _text.text.trim().isNotEmpty &&
        markWord(_sentence.text, _text.text) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.word == null ? 'Kelime ekle' : 'Kelimeyi düzenle',
          style: t.titleLarge,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _text,
          autofocus: widget.word == null,
          autocorrect: false,
          textCapitalization: TextCapitalization.none,
          decoration: const InputDecoration(labelText: 'İngilizce'),
          onChanged: (_) => setState(() {}),
        ),
        if (same != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Panel(
              onTap: () {
                if (same.waiting) {
                  s.saveWord(
                    id: same.id,
                    text: same.text,
                    meaning: same.meaning,
                    sentence: same.sentence,
                  );
                } else {
                  s.learnNow(same.id);
                }
                Navigator.pop(context);
                context.toast('“${same.text}” sıraya alındı.');
              },
              child: Text(
                '“${same.text}” zaten var: ${same.meaning}. Sıraya almak için dokun.',
                style: t.bodyMedium,
              ),
            ),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _meaning,
          decoration: const InputDecoration(labelText: 'Türkçe anlamı'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _sentence,
          minLines: 2,
          maxLines: 4,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: 'Geçtiği cümle',
            helperMaxLines: 2,
            helperText: noMatch
                ? 'Kelime bu cümlede bulunamadı, yine de kaydedebilirsin.'
                : 'Kartın ön yüzünde bu cümle sorulur.',
          ),
          onChanged: (_) => setState(() {}),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('İlk kez gördüm'),
          subtitle: const Text('İkinci kez karşına çıkana kadar beklesin'),
          value: _first,
          onChanged: (v) => setState(() => _first = v),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: !ready
              ? null
              : () async {
                  await s.saveWord(
                    id: widget.word?.id,
                    text: _text.text,
                    meaning: _meaning.text,
                    sentence: _sentence.text,
                    waiting: _first,
                  );
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  context.toast('“${_text.text.trim()}” kaydedildi.');
                },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class ImportSheet extends StatefulWidget {
  const ImportSheet({super.key});
  @override
  State<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<ImportSheet> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Toplu ekle', style: context.text.titleLarge),
      const SizedBox(height: 6),
      Text(
        'Her satıra bir kelime yaz: kelime | anlam | cümle. Cümle isteğe bağlı. Zaten olan kelimeler atlanır.',
        style: context.text.bodyMedium,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _c,
        minLines: 6,
        maxLines: 12,
        autocorrect: false,
        decoration: const InputDecoration(
          hintText: 'deploy | yayına almak | We deployed it last night.',
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: _c.text.trim().isEmpty
            ? null
            : () async {
                final n = await context.storeRead.importLines(_c.text);
                if (!context.mounted) return;
                if (n > 0) Navigator.pop(context);
                context.toast(
                  n > 0 ? '$n kelime eklendi.' : 'Eklenecek yeni kelime bulunamadı. Satır biçimini kontrol et.',
                );
              },
        child: const Text('Ekle'),
      ),
    ],
  );
}

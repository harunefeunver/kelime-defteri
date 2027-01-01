import 'package:material_ui/material_ui.dart';

import '../plan.dart';
import '../store.dart';
import 'kit.dart';
import 'words.dart';

class ErrorsScreen extends StatefulWidget {
  const ErrorsScreen({super.key});
  @override
  State<ErrorsScreen> createState() => _ErrorsScreenState();
}

class _ErrorsScreenState extends State<ErrorsScreen> {
  final _open = <String>{};
  String? _topic;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), t = Theme.of(context).textTheme;
    final all = s.errors, top = s.topTopic;
    final used = errorTopics.where((x) => all.any((e) => e['topic'] == x)).toList();
    final topic = used.contains(_topic) ? _topic : null;
    final list = topic == null ? all : all.where((e) => e['topic'] == topic).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Hata defteri')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'error', backgroundColor: k.cover, foregroundColor: k.onCover,
        onPressed: () => _edit(context), icon: const Icon(Icons.add), label: const Text('Hata yaz')),
      body: all.isEmpty
          ? RuledPaper(
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(gutter + 20, 24, 20, 0),
                  child: Text(
                    'Konuşurken ya da yazarken düzeltilen cümleleri buraya yaz. En sık yaptığın hata haftanın gramer konusu olur.',
                    style: t.bodyLarge),
                ),
              ),
            )
          : ListView(padding: const EdgeInsets.only(bottom: 88), children: [
              if (top != null)
                LineRow(
                  mark: Icon(Icons.flag_outlined, color: k.margin),
                  child: TwoLines('Bu haftanın konusu: ${top.$1}', 'Son iki haftada ${top.$2} kez. Kuralı oku, 5–10 cümle kur.')),
              if (used.length > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Wrap(spacing: 8, children: [
                    for (final x in used)
                      ChoiceChip(label: Text(x), selected: topic == x, onSelected: (on) => setState(() => _topic = on ? x : null)),
                  ]),
                ),
              for (final e in list) _row(context, s, k, t, e),
            ]),
    );
  }

  Widget _row(BuildContext context, Store s, Notebook k, TextTheme t, Json e) {
    final id = e['id'] as String, open = _open.contains(id);
    return LineRow(
      onTap: () => setState(() => open ? _open.remove(id) : _open.add(id)),
      trailing: PopupMenuButton<String>(
        tooltip: 'Seçenekler',
        onSelected: (v) async {
          if (v == 'edit') await _edit(context, e);
          if (v == 'card' && context.mounted) await showAddWord(context, sentence: e['right'] as String);
          if (v == 'del' && context.mounted && await confirm(context, 'Bu hata silinsin mi?', e['wrong'] as String, 'Sil')) {
            s.saveError({...e, 'del': true});
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'card', child: Text('Doğrusundan kart yap')),
          PopupMenuItem(value: 'edit', child: Text('Düzenle')),
          PopupMenuItem(value: 'del', child: Text('Sil')),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(e['wrong'] as String,
            style: TextStyle(
                fontFamily: 'Andika', fontSize: 18, height: 1.4, color: open ? k.pencil : k.ink,
                decoration: open ? TextDecoration.lineThrough : null, decorationColor: k.margin, decorationThickness: 2)),
        if (open)
          Text(e['right'] as String, style: TextStyle(fontFamily: 'Andika', fontSize: 18, height: 1.4, fontWeight: FontWeight.w700, color: k.green)),
        const SizedBox(height: 2),
        Text(open ? '${e['topic']}, ${trDate(DateTime.parse(e['date'] as String))}' : 'Doğrusu ne? Söyle, sonra dokun.', style: t.bodyMedium),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, [Json? e]) => showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _ErrorForm(e));
}

class _ErrorForm extends StatefulWidget {
  const _ErrorForm(this.e);
  final Json? e;
  @override
  State<_ErrorForm> createState() => _ErrorFormState();
}

class _ErrorFormState extends State<_ErrorForm> {
  late final _a = TextEditingController(text: widget.e?['wrong'] as String?);
  late final _b = TextEditingController(text: widget.e?['right'] as String?);
  late String _topic = widget.e?['topic'] as String? ?? errorTopics.first;
  String? _ea, _eb;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const en = TextStyle(fontFamily: 'Andika', fontSize: 18);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(widget.e == null ? 'Hata yaz' : 'Hatayı düzenle', style: Theme.of(context).textTheme.titleLarge),
        TextField(controller: _a, style: en, autocorrect: false, minLines: 1, maxLines: 3,
            decoration: InputDecoration(labelText: 'Ne dedin ya da yazdın?', errorText: _ea)),
        const SizedBox(height: 8),
        TextField(controller: _b, style: en, autocorrect: false, minLines: 1, maxLines: 3, decoration: InputDecoration(labelText: 'Doğrusu', errorText: _eb)),
        const SizedBox(height: 16),
        Wrap(spacing: 8, children: [
          for (final x in errorTopics) ChoiceChip(label: Text(x), selected: _topic == x, onSelected: (_) => setState(() => _topic = x)),
        ]),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            final a = _a.text.trim(), b = _b.text.trim();
            setState(() {
              _ea = a.isEmpty ? 'Yanlış cümleyi yaz.' : null;
              _eb = b.isEmpty ? 'Doğru cümleyi yaz.' : null;
            });
            if (a.isEmpty || b.isEmpty) return;
            StoreScope.read(context).saveError({...?widget.e, 'wrong': a, 'right': b, 'topic': _topic});
            Navigator.pop(context);
          },
          child: const Text('Kaydet')),
      ]),
    );
  }
}

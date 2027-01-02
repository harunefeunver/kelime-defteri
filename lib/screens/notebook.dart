import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';

class NotebookScreen extends StatefulWidget {
  const NotebookScreen({super.key});
  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends State<NotebookScreen> {
  var _writing = false;

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Defter')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Chalk.yellow,
        foregroundColor: Chalk.ink,
        onPressed: () => _writing
            ? context.push(const WritingScreen())
            : context.sheet(const ErrorSheet()),
        icon: const Icon(Icons.add),
        label: Text(_writing ? 'Yeni yazı' : 'Hata yaz'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Hatalar')),
              ButtonSegment(value: true, label: Text('Yazılar')),
            ],
            selected: {_writing},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _writing = v.first),
          ),
          const SizedBox(height: 16),
          if (_writing) ..._writings(context, s) else ..._errors(context, s),
        ],
      ),
    );
  }

  List<Widget> _errors(BuildContext context, AppStore s) {
    final errors = s.errors;
    final top = s.topErrorTopic;
    if (errors.isEmpty) {
      return const [
        EmptyNote(
          'Defter boş',
          'Konuşurken ya da yazarken yaptığın bir hatayı doğrusuyla birlikte yaz. En çok tekrarladığın konu haftanın gramer konusu olur.',
        ),
      ];
    }
    return [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (top != null) ...[
              Text(
                'Bu haftanın konusu: ${top.$1}',
                style: context.text.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                'Son 30 günde ${top.$2} hata bu konudan. Kuralı oku, 5–10 örnek cümle kur.',
                style: context.text.bodyMedium,
              ),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: () =>
                  context.push(const ErrorQuizScreen(block: BlockId.errors)),
              child: const Text('Kendini sına'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      for (final e in errors) ...[
        Panel(
          onTap: () => context.sheet(ErrorSheet(old: e)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                e.wrong,
                style: reading(16, color: context.pal.danger).copyWith(
                  decoration: TextDecoration.lineThrough,
                  decorationColor: context.pal.danger,
                ),
              ),
              Text(e.right, style: reading(17, color: context.pal.ink)),
              if (e.note.isNotEmpty)
                Text(e.note, style: context.text.bodyMedium),
              const SizedBox(height: 4),
              Text(
                '${e.topic}, ${dateShort(e.at)}',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  List<Widget> _writings(BuildContext context, AppStore s) {
    final list = s.writings;
    if (list.isEmpty) {
      return const [
        EmptyNote(
          'Henüz yazı yok',
          'Haftada bir iki kez 150–250 kelimelik kısa bir yazı yaz, Write & Improve ile düzelt.',
        ),
      ];
    }
    return [
      for (final w in list) ...[
        Panel(
          onTap: () => context.push(WritingScreen(old: w)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.prompt, style: context.text.titleSmall),
              const SizedBox(height: 4),
              Text(
                w.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: reading(15, color: context.pal.ink),
              ),
              const SizedBox(height: 4),
              Text(
                '${countWords(w.text)} kelime, ${dateShort(w.at)}',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }
}

class ErrorSheet extends StatefulWidget {
  const ErrorSheet({super.key, this.old});
  final ErrorNote? old;
  @override
  State<ErrorSheet> createState() => _ErrorSheetState();
}

class _ErrorSheetState extends State<ErrorSheet> {
  late final _wrong = TextEditingController(text: widget.old?.wrong);
  late final _right = TextEditingController(text: widget.old?.right);
  late final _note = TextEditingController(text: widget.old?.note);
  late var _topic = widget.old?.topic ?? errorTopics.first;

  @override
  void dispose() {
    _wrong.dispose();
    _right.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.storeRead;
    final ready =
        _wrong.text.trim().isNotEmpty && _right.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.old == null ? 'Hata yaz' : 'Hatayı düzenle',
          style: context.text.titleLarge,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _wrong,
          autofocus: widget.old == null,
          autocorrect: false,
          maxLines: null,
          decoration: const InputDecoration(
            labelText: 'Ne dedin ya da yazdın?',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _right,
          autocorrect: false,
          maxLines: null,
          decoration: const InputDecoration(labelText: 'Doğrusu'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _note,
          maxLines: null,
          decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)'),
        ),
        const SizedBox(height: 14),
        Text('Konu', style: context.text.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final t in errorTopics)
              ChoiceChip(
                label: Text(t),
                selected: _topic == t,
                showCheckmark: false,
                onSelected: (_) => setState(() => _topic = t),
              ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: !ready
              ? null
              : () async {
                  await s.saveError(
                    old: widget.old,
                    wrong: _wrong.text,
                    right: _right.text,
                    topic: _topic,
                    note: _note.text,
                  );
                  if (context.mounted) Navigator.pop(context);
                },
          child: const Text('Kaydet'),
        ),
        if (widget.old != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.pal.danger),
            onPressed: () async {
              if (!await context.confirm(
                    'Bu hata silinsin mi?',
                    'Defterden kalıcı olarak çıkar.',
                    'Sil',
                  ) ||
                  !context.mounted) {
                return;
              }
              Navigator.pop(context);
              await s.deleteError(widget.old!.id);
            },
            child: const Text('Sil'),
          ),
      ],
    );
  }
}

/// Hatalı cümleyi gösterir, doğrusunu hatırlatır.
class ErrorQuizScreen extends StatefulWidget {
  const ErrorQuizScreen({super.key, required this.block});
  final BlockId block;
  @override
  State<ErrorQuizScreen> createState() => _ErrorQuizScreenState();
}

class _ErrorQuizScreenState extends State<ErrorQuizScreen> {
  late final List<ErrorNote> _list;
  final _started = DateTime.now();
  final _input = TextEditingController();
  var _i = 0;
  var _shown = false;

  @override
  void initState() {
    super.initState();
    // Son iki haftanın hataları; yoksa en yeni 15.
    final s = context.storeRead;
    final all = s.errors;
    final since = s.now().subtract(const Duration(days: 14));
    final recent = all.where((e) => e.at.isAfter(since)).toList();
    _list = (recent.isEmpty ? all : recent).take(15).toList()..shuffle();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final min = max(1, DateTime.now().difference(_started).inMinutes);
    await context.storeRead.addMinutes(widget.block, min);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final white = t.bodyLarge?.copyWith(color: Chalk.white);
    final end = _i >= _list.length;
    final topic = context.store.topErrorTopic;
    return BoardScaffold(
      title: Text(end ? 'Hata defteri' : '${_i + 1} / ${_list.length}'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: end
                          ? [
                              Text(
                                _list.isEmpty ? 'Defter boş' : 'Hepsi bu kadar',
                                style: t.headlineMedium?.copyWith(
                                  color: Chalk.white,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                topic == null
                                    ? 'Bugün yaptığın bir hatayı doğrusuyla birlikte yaz.'
                                    : 'Şimdi en çok hata yaptığın konuya bak: ${topic.$1}. Kuralı oku ve 5–10 örnek cümle kur.',
                                style: white,
                              ),
                              const SizedBox(height: 20),
                              ChalkButton(
                                'Hata yaz',
                                color: Chalk.lilac,
                                onPressed: () =>
                                    context.sheet(const ErrorSheet()),
                              ),
                            ]
                          : [
                              Text('Bu cümlenin doğrusu ne?', style: white),
                              const SizedBox(height: 10),
                              Text(
                                _list[_i].wrong,
                                style: reading(25, color: Chalk.pink),
                              ),
                              const SizedBox(height: 20),
                              if (_shown) ...[
                                Text(
                                  _list[_i].right,
                                  style: reading(25, color: Chalk.mint),
                                ),
                                if (_input.text.trim().isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Sen: ${_input.text.trim()}',
                                    style: white,
                                  ),
                                ],
                                if (_list[_i].note.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(_list[_i].note, style: white),
                                ],
                              ] else
                                TextField(
                                  controller: _input,
                                  autocorrect: false,
                                  maxLines: null,
                                  style: reading(17, color: Chalk.ink),
                                  decoration: InputDecoration(
                                    fillColor: Chalk.white,
                                    hintText: 'Doğrusunu yaz ya da sesli söyle',
                                    hintStyle: t.bodyMedium?.copyWith(
                                      color: Palette.light.muted,
                                    ),
                                  ),
                                ),
                            ],
                    ),
                  ),
                ),
              ),
            ),
            ChalkButton(
              end
                  ? 'Bitir ve kaydet'
                  : _shown
                  ? 'Sonraki'
                  : 'Doğrusunu göster',
              onPressed: end
                  ? _finish
                  : () => setState(() {
                      if (_shown) {
                        _i++;
                        _input.clear();
                      }
                      _shown = !_shown;
                    }),
            ),
          ],
        ),
      ),
    );
  }
}

class WritingScreen extends StatefulWidget {
  const WritingScreen({super.key, this.old});
  final Writing? old;
  @override
  State<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<WritingScreen> {
  late final AppStore s;
  late final _text = TextEditingController(text: widget.old?.text);
  late String _prompt =
      widget.old?.prompt ??
      writingTopics[DateTime.now().day % writingTopics.length];
  final _started = DateTime.now();
  Timer? _save;
  String? _id;

  @override
  void initState() {
    super.initState();
    s = context.storeRead;
    _id = widget.old?.id;
  }

  @override
  void dispose() {
    _save?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _store() async {
    _save?.cancel();
    if (_text.text.trim().isEmpty) return;
    _id = await s.saveWriting(
      old: widget.old,
      id: _id,
      prompt: _prompt,
      text: _text.text,
    );
  }

  Future<void> _finish() async {
    await _store();
    await s.addMinutes(
      BlockId.output,
      // Açık unutulan ekran süreyi şişirmesin.
      DateTime.now().difference(_started).inMinutes.clamp(1, 60),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final n = countWords(_text.text);
    return PopScope(
      onPopInvokedWithResult: (_, _) => unawaited(_store()),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Yazı'),
          actions: [
            if (widget.old != null)
              IconButton(
                tooltip: 'Yazıyı sil',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (!await context.confirm(
                        'Yazı silinsin mi?',
                        'Bu işlem geri alınamaz.',
                        'Sil',
                      ) ||
                      !context.mounted) {
                    return;
                  }
                  _save?.cancel();
                  _text.clear();
                  Navigator.pop(context);
                  await s.deleteWriting(widget.old!.id);
                },
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _prompt,
                        style: reading(
                          17,
                          color: context.pal.ink,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (widget.old == null)
                      IconButton(
                        tooltip: 'Başka konu',
                        icon: const Icon(Icons.refresh),
                        onPressed: () => setState(
                          () => _prompt =
                              writingTopics[(writingTopics.indexOf(_prompt) +
                                      1) %
                                  writingTopics.length],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: TextField(
                    controller: _text,
                    expands: true,
                    maxLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    style: reading(17, color: context.pal.ink),
                    decoration: const InputDecoration(
                      hintText: 'İngilizce yazmaya başla',
                    ),
                    onChanged: (_) {
                      setState(() {});
                      _save?.cancel();
                      _save = Timer(const Duration(seconds: 2), _store);
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  n < 150
                      ? '$n kelime, hedefe ${150 - n} kaldı'
                      : n <= 250
                      ? '$n kelime, hedefe ulaştın'
                      : '$n kelime, kısa tutmak da bir beceri',
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: n == 0
                            ? null
                            : () async {
                                await Clipboard.setData(
                                  ClipboardData(text: _text.text),
                                );
                                await _store();
                                if (context.mounted) {
                                  context.toast(
                                    'Yazı kopyalandı, siteye yapıştır.',
                                  );
                                  await context.open(
                                    'https://writeandimprove.com/free',
                                  );
                                }
                              },
                        child: const Text('Kopyala ve düzelt'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: n == 0 ? null : _finish,
                        child: const Text('Bitir'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

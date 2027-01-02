import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../core/plan.dart';
import '../core/services.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'notebook.dart';

enum SpeakMode {
  fourThreeTwo('432', '4/3/2 konuşma', [240, 180, 120]),
  summary('summary', 'Sesli özet', [120]),
  monthly('monthly', 'Aylık kayıt', [120]);

  const SpeakMode(this.kind, this.title, this.rounds);
  final String kind, title;
  final List<int> rounds;
}

class SpeakScreen extends StatefulWidget {
  const SpeakScreen(this.mode, {super.key});
  final SpeakMode mode;
  @override
  State<SpeakScreen> createState() => _SpeakScreenState();
}

class _SpeakScreenState extends State<SpeakScreen> with WidgetsBindingObserver {
  final _rec = AudioRecorder();
  late String _topic = switch (widget.mode) {
    SpeakMode.fourThreeTwo =>
      speakTopics[DateTime.now().difference(DateTime(2024)).inDays.abs() ~/
          7 %
          speakTopics.length],
    SpeakMode.summary => 'Bugün dinlediğin ya da okuduğun şey',
    SpeakMode.monthly => monthlyTopic,
  };
  Timer? _tick;
  DateTime? _start;
  String? _file;
  var _round = 0;
  var _spoken = 0;
  var _busy = false;
  var _noMic = false;

  List<int> get _rounds => widget.mode.rounds;
  bool get _over => _round >= _rounds.length;
  int get _elapsed =>
      _start == null ? 0 : DateTime.now().difference(_start!).inSeconds;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    unawaited(_Player.stop());
    unawaited(_close());
    super.dispose();
  }

  Future<void> _close() async {
    try {
      if (_start != null && _file != null) {
        await _rec.stop();
        await File(await recordingPath(_file!)).delete();
      }
      await _rec.dispose();
    } catch (_) {}
    Speech.reset();
  }

  /// Arka plana geçince kayıt durur; o ana kadarki konuşma saklanır.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused && _start != null) _stop();
  }

  Future<void> _begin() async {
    if (_busy) return;
    setState(() => _busy = true);
    _file = null;
    try {
      if (await _rec.hasPermission()) {
        final name =
            '${widget.mode.kind}_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _rec.start(
          const RecordConfig(bitRate: 64000, sampleRate: 44100, numChannels: 1),
          path: await recordingPath(name),
        );
        _file = name;
        _noMic = false;
      } else {
        _noMic = true;
      }
    } catch (e) {
      debugPrint('Kayıt: $e');
      _noMic = true;
    }
    _busy = false;
    if (!mounted) {
      // Mikrofon açılırken çıkıldıysa yarım dosya kalmasın.
      if (_file != null) {
        final f = File(await recordingPath(_file!));
        if (await f.exists()) await f.delete();
      }
      return;
    }
    setState(() => _start = DateTime.now());
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_elapsed >= _rounds[_round]) {
        HapticFeedback.heavyImpact();
        _stop();
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _stop() async {
    if (_busy || _start == null) return;
    _busy = true;
    _tick?.cancel();
    final sec = min(_elapsed, _rounds[_round]);
    final file = _file;
    final s = context.storeRead;
    _start = null;
    _file = null;
    try {
      if (file != null) {
        await _rec.stop();
        await s.addRecording(widget.mode.kind, _topic, file, sec);
      }
    } catch (e) {
      debugPrint('Kayıt: $e');
    }
    _spoken += sec;
    _round++;
    _busy = false;
    if (mounted) setState(() {});
  }

  Future<void> _finish() async {
    await context.storeRead.addMinutes(
      BlockId.output,
      max(1, (_spoken / 60).round()),
      done: widget.mode != SpeakMode.monthly,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final white = t.bodyLarge?.copyWith(color: Chalk.white);
    final talking = _start != null;
    final target = _over ? 0 : _rounds[_round];
    final left = target - _elapsed;
    final mine = context.store.recordings
        .where((r) => r.kind == widget.mode.kind)
        .toList();
    return PopScope(
      canPop: !talking,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await context.confirm(
          'Konuşma yarıda kalsın mı?',
          'Bu turun kaydı silinir.',
          'Çık',
        );
        if (ok && context.mounted) {
          _tick?.cancel();
          Navigator.of(context).pop();
        }
      },
      child: BoardScaffold(
        title: Text(widget.mode.title),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                children: [
                  Text(
                    _topic,
                    style: reading(25, color: Chalk.white, height: 1.35),
                  ),
                  if (widget.mode == SpeakMode.fourThreeTwo &&
                      _round == 0 &&
                      !talking)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Chalk.yellow,
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () => setState(
                          () => _topic =
                              speakTopics[(speakTopics.indexOf(_topic) + 1) %
                                  speakTopics.length],
                        ),
                        child: const Text('Başka konu'),
                      ),
                    ),
                  const SizedBox(height: 20),
                  if (!_over) ...[
                    Text(
                      clock(left),
                      style: t.headlineMedium?.copyWith(
                        color: Chalk.white,
                        fontSize: 84,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final (i, r) in _rounds.indexed) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            flex: r,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                minHeight: 14,
                                color: Chalk.pink,
                                backgroundColor: Chalk.white.withValues(
                                  alpha: .15,
                                ),
                                value: i < _round
                                    ? 1
                                    : i == _round
                                    ? _elapsed / r
                                    : 0,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      talking
                          ? (_noMic
                                ? 'Mikrofon izni yok, kayıt alınmıyor. Yine de konuş.'
                                : 'Kayıt alınıyor.')
                          : switch (widget.mode) {
                              SpeakMode.fourThreeTwo =>
                                _round == 0
                                    ? 'Aynı konuyu üç kez anlatacaksın. Her seferinde süre kısalır, sen hızlanırsın.'
                                    : 'Şimdi aynı şeyi ${_rounds[_round] ~/ 60} dakikada anlat.',
                              SpeakMode.summary =>
                                'Notlarına bakmadan, kendi cümlelerinle anlat.',
                              SpeakMode.monthly => 'Her ay aynı konuyu anlatırsın, böylece farkı duyarsın.',
                            },
                      style: white,
                    ),
                  ] else ...[
                    Text(
                      'Bitti, şimdi dinle',
                      style: t.headlineMedium?.copyWith(color: Chalk.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Takıldığın yerleri ve hatalarını deftere yaz.',
                      style: white,
                    ),
                    const SizedBox(height: 16),
                    for (final r in mine.reversed.take(_rounds.length))
                      RecordingTile(r, onBoard: true),
                    if (widget.mode == SpeakMode.monthly &&
                        mine.length > 1) ...[
                      const SizedBox(height: 16),
                      Text('İlk kaydın', style: white),
                      RecordingTile(mine.first, onBoard: true),
                    ],
                    const SizedBox(height: 16),
                    ChalkButton(
                      'Hata yaz',
                      color: Chalk.lilac,
                      onPressed: () => context.sheet(const ErrorSheet()),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: ChalkButton(
                _over
                    ? 'Kaydet ve çık'
                    : talking
                    ? 'Bu turu bitir'
                    : _busy
                    ? 'Mikrofon açılıyor'
                    : 'Konuşmaya başla',
                color: Chalk.pink,
                onPressed: _busy
                    ? null
                    : _over
                    ? _finish
                    : talking
                    ? _stop
                    : _begin,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aynı anda tek kayıt çalsın diye ortak oynatıcı.
class _Player {
  static final player = AudioPlayer();
  static final playing = ValueNotifier<String?>(null);
  static bool _wired = false;

  static Future<void> stop() async {
    if (playing.value == null) return;
    await player.stop();
    playing.value = null;
  }

  static Future<void> toggle(Recording r) async {
    if (!_wired) {
      _wired = true;
      player.onPlayerComplete.listen((_) => playing.value = null);
    }
    if (playing.value == r.id) {
      await player.stop();
      playing.value = null;
      return;
    }
    await Speech.stop();
    Speech.reset();
    playing.value = r.id;
    try {
      await player.play(DeviceFileSource(await recordingPath(r.file)));
    } catch (_) {
      playing.value = null;
      rethrow;
    }
  }
}

class RecordingTile extends StatelessWidget {
  const RecordingTile(this.r, {super.key, this.onBoard = false});
  final Recording r;
  final bool onBoard;

  @override
  Widget build(BuildContext context) {
    final color = onBoard ? Chalk.white : context.pal.ink;
    final t = context.text;
    return ValueListenableBuilder(
      valueListenable: _Player.playing,
      builder: (context, id, _) => Row(
        children: [
          IconButton(
            tooltip: id == r.id ? 'Durdur' : 'Dinle',
            iconSize: 34,
            color: onBoard ? Chalk.pink : Theme.of(context).colorScheme.primary,
            icon: Icon(id == r.id ? Icons.stop_circle : Icons.play_circle),
            onPressed: () async {
              try {
                await _Player.toggle(r);
              } catch (_) {
                if (context.mounted) context.toast('Kayıt açılamadı.');
              }
            },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.topic,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleSmall?.copyWith(color: color),
                ),
                Text(
                  '${clock(r.seconds)}, ${dateShort(r.at)}',
                  style: t.bodySmall?.copyWith(color: onBoard ? color : null),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Kaydı sil',
            color: onBoard ? color : context.pal.muted,
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final s = context.storeRead;
              if (!await context.confirm(
                'Kayıt silinsin mi?',
                'Ses dosyası bu cihazdan silinir.',
                'Sil',
              )) {
                return;
              }
              if (_Player.playing.value == r.id) await _Player.toggle(r);
              await s.deleteRecording(r.id);
              final f = File(await recordingPath(r.file));
              if (await f.exists()) await f.delete();
            },
          ),
        ],
      ),
    );
  }
}

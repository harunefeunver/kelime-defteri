import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'placement.dart';
import 'settings.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _score = TextEditingController();
  int _stage = 0;
  int _minutes = 60;

  int? get _value {
    final v = int.tryParse(_score.text);
    return v != null && v >= 1 && v <= 100 ? v : null;
  }

  @override
  void dispose() {
    _score.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: context.pal.board,
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.paddingOf(context).top + 36,
                24,
                32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _GrowingDots(),
                  const SizedBox(height: 24),
                  Text(
                    'Kelimeyi unutmak üzereyken sor, kalıcı olsun.',
                    style: t.headlineMedium?.copyWith(color: Chalk.white),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Kelime Defteri, İngilizce kelimeleri aralıklı tekrarla öğretir ve günlük çalışmanı düzenler.',
                    style: t.bodyLarge?.copyWith(color: Chalk.white),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Seviyen'),
                  Text(
                    'Kısa testi çöz ya da aşamanı kendin seç. İstediğin zaman değiştirebilirsin.',
                    style: t.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      final v = await context.push<int>(
                        const PlacementScreen(),
                      );
                      if (v != null && mounted) setState(() => _stage = v);
                    },
                    child: const Text('Kısa seviye testini çöz'),
                  ),
                  const SizedBox(height: 12),
                  StagePicker(
                    value: _stage,
                    onChanged: (v) => setState(() => _stage = v),
                  ),
                  Text(stages[_stage].hint, style: t.bodyMedium),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _score,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'EF SET puanı (isteğe bağlı)',
                      helperText: _value == null
                          ? null
                          : 'Seviyen ${levelForScore(_value!)}',
                      errorText: _score.text.isNotEmpty && _value == null
                          ? '1 ile 100 arasında bir sayı yaz'
                          : null,
                    ),
                    onChanged: (_) => setState(() {
                      if (_value != null) {
                        _stage = stageForLevel(levelForScore(_value!));
                      }
                    }),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          context.open('https://www.efset.org/cefr/'),
                      child: const Text(
                        'EF SET testini aç (50 dakika, ücretsiz)',
                      ),
                    ),
                  ),
                  const SectionTitle('Günlük süren'),
                  MinutesPicker(
                    value: _minutes,
                    onChanged: (v) => setState(() => _minutes = v),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: () => context.storeRead.finishOnboarding(
                      stage: _stage,
                      minutes: _minutes,
                      score: _value,
                    ),
                    child: const Text('Başla'),
                  ),
                  TextButton(
                    onPressed: () => importBackup(context),
                    child: const Text('Diğer cihazımdaki yedeği yükle'),
                  ),
                  SizedBox(height: 20 + MediaQuery.paddingOf(context).bottom),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StagePicker extends StatelessWidget {
  const StagePicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (var i = 0; i < stages.length; i++)
        ChoiceChip(
          label: Text(stages[i].name),
          selected: value == i,
          onSelected: (_) => onChanged(i),
        ),
    ],
  );
}

class MinutesPicker extends StatelessWidget {
  const MinutesPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<int>(
    segments: const [
      ButtonSegment(value: 60, label: Text('Günde 1 saat')),
      ButtonSegment(value: 120, label: Text('Günde 2 saat')),
    ],
    selected: {value},
    onSelectionChanged: (s) => onChanged(s.first),
    showSelectedIcon: false,
    style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 48))),
  );
}

/// Açılışta bir kez, giderek açılan aralıklarla beliren noktalar.
class _GrowingDots extends StatelessWidget {
  const _GrowingDots();

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 1600),
      builder: (_, v, _) => SizedBox(
        height: 18,
        width: double.infinity,
        child: CustomPaint(painter: _DotsPainter(v)),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const at = [0.0, .07, .18, .36, .62, 1.0];
    for (final a in at) {
      final k = ((t * 1.25 - a) / .2).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(8 + (size.width - 16) * a, size.height / 2),
        7 * k,
        Paint()..color = a == 1 ? Chalk.yellow : Chalk.white,
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter o) => o.t != t;
}

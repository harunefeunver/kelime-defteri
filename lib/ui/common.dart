import 'dart:math';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../core/services.dart';
import '../core/srs.dart';
import '../core/store.dart';
import 'theme.dart';

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);

  static AppStore of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

extension StoreX on BuildContext {
  /// Değişince ekranı yeniler; yalnızca build içinde kullan.
  AppStore get store => StoreScope.of(this);

  /// Dinlemeden okur; düğme ve initState için.
  AppStore get storeRead =>
      getInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  void toast(String m) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  Future<T?> push<T>(Widget page) =>
      Navigator.of(this).push<T>(MaterialPageRoute(builder: (_) => page));

  Future<T?> sheet<T>(Widget child) => showModalBottomSheet<T>(
    context: this,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: SafeArea(top: false, child: child),
      ),
    ),
  );

  Future<void> open(String url) async {
    if (!await openUrl(url) && mounted) {
      toast('Bağlantı açılamadı. İnternetini kontrol et.');
    }
  }

  Future<bool> confirm(String title, String body, String action) async =>
      await showDialog<bool>(
        context: this,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

String dateLong(DateTime d) => DateFormat('d MMMM EEEE', 'tr').format(d);
String dateShort(DateTime d) => DateFormat('d MMM y', 'tr').format(d);
String clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
String hours(int min) => min < 60
    ? '$min dk'
    : min % 60 == 0
    ? '${min ~/ 60} sa'
    : '${min ~/ 60} sa ${min % 60} dk';

Color blockColor(BlockId b) => switch (b) {
  BlockId.vocab => Chalk.yellow,
  BlockId.listen || BlockId.fun => Chalk.blue,
  BlockId.read => Chalk.mint,
  BlockId.output || BlockId.weekly => Chalk.pink,
  BlockId.errors => Chalk.lilac,
};

/// Koyu yeşil tahta zemini üzerindeki tam ekranlar.
class BoardScaffold extends StatelessWidget {
  const BoardScaffold({
    super.key,
    required this.body,
    this.title,
    this.actions = const [],
  });
  final Widget body;
  final Widget? title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: context.pal.board,
      appBar: AppBar(
        backgroundColor: context.pal.board,
        foregroundColor: Chalk.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: IconButton(
          tooltip: 'Kapat',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: title,
        titleTextStyle: context.text.titleMedium?.copyWith(color: Chalk.white),
        actions: actions,
      ),
      body: SafeArea(top: false, child: body),
    ),
  );
}

/// Tahtadaki ana düğme: sarı tebeşir.
class ChalkButton extends StatelessWidget {
  const ChalkButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.color = Chalk.yellow,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Chalk.ink,
      disabledBackgroundColor: Chalk.white.withValues(alpha: .15),
      disabledForegroundColor: Chalk.white.withValues(alpha: .6),
      minimumSize: const Size.fromHeight(54),
    ),
    onPressed: onPressed,
    icon: icon == null ? null : Icon(icon),
    label: Text(label, textAlign: TextAlign.center),
  );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = 16});
  final Widget child;
  final VoidCallback? onTap;
  final double padding;

  @override
  Widget build(BuildContext context) => Material(
    color: context.pal.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 28, 0, 10),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: context.text.titleLarge),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.title, this.body, {super.key, this.action});
  final String title, body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.text.titleLarge),
        const SizedBox(height: 6),
        Text(body, style: context.text.bodyMedium),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}

/// Uygulamanın imzası: bir kelimenin tekrar tarihleri, gerçek aralıklarıyla.
/// Dolu noktalar geçmiş, içi boş noktalar "İyi" denirse gelecek tekrarlar.
class SpacingLine extends StatelessWidget {
  const SpacingLine({
    super.key,
    required this.card,
    required this.now,
    required this.color,
    required this.accent,
    this.labels = true,
  });
  final CardState card;
  final DateTime now;
  final Color color, accent;
  final bool labels;

  @override
  Widget build(BuildContext context) {
    final history = card.history.length > 5
        ? card.history.sublist(card.history.length - 5)
        : card.history;
    final past = [
      for (final h in history)
        if (daysBetween(h, now) > 0) daysBetween(h, now),
    ];
    final scheduled = !card.learning && daysBetween(now, card.due) > 0;
    final future = scheduled
        ? [
            daysBetween(now, card.due),
            for (final d in Srs.forecast(card, card.due, count: 2))
              daysBetween(now, card.due) + d,
          ]
        : Srs.forecast(card, now, count: past.length > 2 ? 3 : 4);
    return Semantics(
      label:
          '${past.length} gün önceki tekrar. Sonraki tekrar ${Srs.daysLabel(future.first)} sonra.',
      child: ExcludeSemantics(
        child: SizedBox(
          height: labels ? 44 : 16,
          width: double.infinity,
          child: CustomPaint(
            painter: _SpacingPainter(
              past,
              future,
              color,
              accent,
              labels ? context.text.labelSmall! : null,
              MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpacingPainter extends CustomPainter {
  _SpacingPainter(
    this.past,
    this.future,
    this.color,
    this.accent,
    this.label,
    this.scaler,
  );
  final List<int> past, future;
  final Color color, accent;
  final TextStyle? label;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    // Kök ölçeği: uzun aralıklar sığar, büyüme yine gözle görülür.
    final days = [for (final p in past) -p, 0, ...future];
    final start = days.first;
    double f(int d) => sqrt((d - start).toDouble());
    final total = f(days.last);
    const pad = 10.0, r = 5.0, y = 8.0;
    double x(int d) =>
        pad + (size.width - 2 * pad) * (total == 0 ? 0 : f(d) / total);

    canvas.drawLine(
      Offset(x(days.first), y),
      Offset(x(days.last), y),
      Paint()
        ..color = color.withValues(alpha: .35)
        ..strokeWidth = 1.5,
    );
    final fill = Paint()..color = color;
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final hole = Paint()..blendMode = BlendMode.clear;
    for (final d in days) {
      final c = Offset(x(d), y);
      if (d < 0) {
        canvas.drawCircle(c, r, fill);
      } else if (d == 0) {
        canvas.drawCircle(c, r + 2, Paint()..color = accent);
      } else {
        canvas.saveLayer(Rect.fromCircle(center: c, radius: r + 3), Paint());
        canvas.drawCircle(c, r, ring);
        canvas.drawCircle(c, r - 1, hole);
        canvas.restore();
      }
    }
    if (label == null) return;
    var right = double.negativeInfinity;
    for (final d in days.where((d) => d >= 0)) {
      final tp = TextPainter(
        text: TextSpan(
          text: d == 0 ? 'bugün' : Srs.daysLabel(d),
          style: label!.copyWith(color: color),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final left = (x(d) - tp.width / 2).clamp(0.0, size.width - tp.width);
      if (left < right + 6) continue;
      tp.paint(canvas, Offset(left, y + 14));
      right = left + tp.width;
    }
  }

  @override
  bool shouldRepaint(_SpacingPainter o) =>
      o.past.toString() != past.toString() ||
      o.future.toString() != future.toString() ||
      o.color != color;
}

/// Hedef kelimesi tebeşir rengiyle öne çıkan cümle.
class SentenceText extends StatelessWidget {
  const SentenceText(
    this.word, {
    super.key,
    required this.size,
    required this.color,
    required this.accent,
    this.blank = false,
    this.align = TextAlign.start,
  });
  final Word word;
  final double size;
  final Color color, accent;
  final bool blank;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final (a, w, b) = word.parts;
    return Text.rich(
      TextSpan(
        style: reading(size, color: color),
        children: [
          TextSpan(text: a),
          TextSpan(
            text: blank ? '\u2007' * max(4, w.length) : w,
            style: TextStyle(
              color: accent,
              decoration: TextDecoration.underline,
              decorationColor: accent,
              decorationThickness: blank ? 1.5 : 1,
            ),
          ),
          TextSpan(text: b),
        ],
      ),
      textAlign: align,
      semanticsLabel: blank ? '$a boşluk $b' : null,
    );
  }
}

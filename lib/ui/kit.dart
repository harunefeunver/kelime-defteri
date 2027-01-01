import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../store.dart';

/// Defter renkleri: mavi kap, beyaz etiket, çizgili sayfa, kırmızı kenar çizgisi.
class Notebook extends ThemeExtension<Notebook> {
  const Notebook({
    required this.cover, required this.onCover, required this.paper, required this.desk, required this.line,
    required this.margin, required this.ink, required this.pencil, required this.blue, required this.green, required this.amber,
  });
  final Color cover, onCover, paper, desk, line, margin, ink, pencil, blue, green, amber;

  static const light = Notebook(
    cover: Color(0xFF1F4690), onCover: Color(0xFFFFFFFF), paper: Color(0xFFFFFFFF), desk: Color(0xFFE6ECF5),
    line: Color(0xFFCBD9EC), margin: Color(0xFFE0526A), ink: Color(0xFF14213D), pencil: Color(0xFF55617A),
    blue: Color(0xFF1F4690), green: Color(0xFF1B7A50), amber: Color(0xFF96600A),
  );
  static const dark = Notebook(
    cover: Color(0xFF234C99), onCover: Color(0xFFFFFFFF), paper: Color(0xFF17233C), desk: Color(0xFF0E172A),
    line: Color(0xFF2B3C5E), margin: Color(0xFFC9495F), ink: Color(0xFFEAF0FA), pencil: Color(0xFFA6B4CD),
    blue: Color(0xFF8DB2F5), green: Color(0xFF6CCB9C), amber: Color(0xFFE8B45A),
  );
  static Notebook of(BuildContext c) => Theme.of(c).extension<Notebook>()!;

  @override
  Notebook copyWith() => this;
  @override
  Notebook lerp(Notebook? other, double t) => t < .5 ? this : other ?? this;
}

ThemeData notebookTheme(Brightness b) {
  final k = b == Brightness.light ? Notebook.light : Notebook.dark;
  final scheme = ColorScheme.fromSeed(seedColor: k.cover, brightness: b).copyWith(
    primary: k.blue, onPrimary: b == Brightness.light ? Colors.white : const Color(0xFF0E172A),
    surface: k.paper, onSurface: k.ink, onSurfaceVariant: k.pencil, outline: k.pencil, outlineVariant: k.line, error: k.margin,
  );
  const btn = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8)));
  final base = ThemeData(colorScheme: scheme, fontFamily: 'Hanken', scaffoldBackgroundColor: k.paper, extensions: [k]);
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: k.ink, displayColor: k.ink).copyWith(
          titleLarge: TextStyle(fontFamily: 'Hanken', fontSize: 22, fontWeight: FontWeight.w700, color: k.ink, height: 1.25),
          titleMedium: TextStyle(fontFamily: 'Hanken', fontSize: 17, fontWeight: FontWeight.w600, color: k.ink, height: 1.3),
          bodyLarge: TextStyle(fontFamily: 'Hanken', fontSize: 16, color: k.ink, height: 1.45, letterSpacing: 0),
          bodyMedium: TextStyle(fontFamily: 'Hanken', fontSize: 15, color: k.pencil, height: 1.4, letterSpacing: 0),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: k.paper, foregroundColor: k.ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Hanken', fontSize: 22, fontWeight: FontWeight.w700, color: k.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: k.paper, indicatorColor: k.desk, elevation: 0, height: 68,
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: 'Hanken', fontSize: 12, fontWeight: FontWeight.w600, color: k.ink)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: btn, minimumSize: const Size(64, 50),
        textStyle: const TextStyle(fontFamily: 'Hanken', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: btn, minimumSize: const Size(64, 50), side: BorderSide(color: k.pencil), foregroundColor: k.ink,
        textStyle: const TextStyle(fontFamily: 'Hanken', fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: UnderlineInputBorder(borderSide: BorderSide(color: k.pencil)),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: k.pencil)),
      labelStyle: TextStyle(color: k.pencil), hintStyle: TextStyle(color: k.pencil),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: k.paper, selectedColor: k.cover, side: BorderSide(color: k.line), showCheckmark: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(6))),
      labelStyle: TextStyle(
          fontFamily: 'Hanken', fontSize: 14, fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? k.onCover : k.ink)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: k.paper, showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
  static Store read(BuildContext c) => c.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

const gutter = 56.0;

/// Çizgili defter satırı: solda kenar boşluğu, kırmızı çizgi, sağda yazı.
class LineRow extends StatelessWidget {
  const LineRow({super.key, this.mark, required this.child, this.onTap, this.trailing, this.rule = true, this.pad = 14});
  final Widget? mark, trailing;
  final Widget child;
  final VoidCallback? onTap;
  final bool rule;
  final double pad;

  @override
  Widget build(BuildContext context) {
    final k = Notebook.of(context);
    return CustomPaint(
      painter: _LinePainter(k, rule),
      child: InkWell(
        onTap: onTap,
        child: Row(children: [
          SizedBox(width: gutter, child: Center(child: mark)),
          Expanded(child: Padding(padding: EdgeInsets.fromLTRB(16, pad, 12, pad), child: child)),
          if (trailing != null) Padding(padding: const EdgeInsets.only(right: 12), child: trailing),
        ]),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.k, this.rule);
  final Notebook k;
  final bool rule;
  @override
  void paint(Canvas c, Size s) {
    if (rule) c.drawLine(Offset(0, s.height - .5), Offset(s.width, s.height - .5), Paint()..color = k.line);
    c.drawLine(Offset(gutter, 0), Offset(gutter, s.height), Paint()..color = k.margin..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.k != k || o.rule != rule;
}

/// Kenar çizgili boş sayfa. Çizgiler yalnızca [RuleFill] olan yere çizilir, yazının üstünden geçmez.
class RuledPaper extends StatelessWidget {
  const RuledPaper({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Notebook.of(context).paper,
        child: CustomPaint(painter: _LinePainter(Notebook.of(context), false), child: child),
      );
}

class RuleFill extends StatelessWidget {
  const RuleFill({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RulesPainter(Notebook.of(context).line), child: const SizedBox.expand());
}

class _RulesPainter extends CustomPainter {
  _RulesPainter(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    for (var y = s.height - 36; y > 0; y -= 36) {
      c.drawLine(Offset(0, y), Offset(s.width, y), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_RulesPainter o) => o.color != color;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => LineRow(
        pad: 18,
        trailing: trailing,
        child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
      );
}

class TwoLines extends StatelessWidget {
  const TwoLines(this.title, this.sub, {super.key, this.english = false, this.done = false});
  final String title, sub;
  final bool english, done;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: t.titleMedium!.copyWith(
              fontFamily: english ? 'Andika' : null, fontSize: english ? 18 : null, color: done ? Notebook.of(context).pencil : null)),
      if (sub.isNotEmpty) Text(sub, style: t.bodyMedium),
    ]);
  }
}

/// Hedef kelimesi kırmızı kalemle çizilmiş (ya da boş bırakılmış) cümle.
class SentenceText extends StatelessWidget {
  const SentenceText(this.word, {super.key, this.size = 26, this.blank = false});
  final Word word;
  final double size;
  final bool blank;
  @override
  Widget build(BuildContext context) {
    final k = Notebook.of(context);
    final parts = word.sentence.isEmpty ? [(word.id, true)] : word.parts;
    return Text.rich(
      TextSpan(children: [
        for (final (t, target) in parts)
          if (!target)
            TextSpan(text: t)
          else if (blank)
            TextSpan(text: '______', semanticsLabel: 'boşluk', style: TextStyle(color: k.margin))
          else
            TextSpan(
              text: t,
              style: TextStyle(
                  fontWeight: FontWeight.w700, decoration: TextDecoration.underline, decorationColor: k.margin, decorationThickness: 2),
            ),
      ]),
      style: TextStyle(fontFamily: 'Andika', fontSize: size, height: 1.5, color: k.ink),
    );
  }
}

class Speaker {
  static final _tts = FlutterTts();
  static String? _lang;
  static Future<void> say(String text, {required bool british}) async {
    try {
      final l = british ? 'en-GB' : 'en-US';
      if (_lang != l) {
        await _tts.setLanguage(l);
        await _tts.setSpeechRate(0.45);
        _lang = l;
      }
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // Cihazda konuşma motoru yoksa kart sessiz çalışmaya devam eder.
    }
  }
}

Future<void> openUrl(BuildContext context, String url) async {
  final m = ScaffoldMessenger.of(context);
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) m.showSnackBar(SnackBar(content: Text('Bağlantı açılamadı: $url')));
}

void toast(BuildContext c, String t) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(t)));

Future<void> push(BuildContext c, Widget page) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => page));

Future<bool> confirm(BuildContext c, String title, String body, String action) async =>
    await showDialog<bool>(
      context: c,
      builder: (x) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(x, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

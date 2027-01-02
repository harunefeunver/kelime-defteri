// İkonu yeniden üretmek için: flutter test tool/make_icon_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

Future<void> draw(
  String path, {
  required bool background,
  required double scale,
}) async {
  const n = 1024.0;
  final r = PictureRecorder();
  final c = Canvas(r);
  if (background) {
    c.drawRect(
      const Rect.fromLTWH(0, 0, n, n),
      Paint()..color = const Color(0xFF1D4D3F),
    );
  }
  c.translate(n / 2, n / 2);
  c.scale(scale);
  c.translate(-n / 2, -n / 2);
  // Giderek açılan aralıklar: son nokta sarı tebeşir.
  const pts = [(190.0, 30.0), (290.0, 38.0), (450.0, 50.0), (760.0, 96.0)];
  for (final (i, (x, rad)) in pts.indexed) {
    c.drawCircle(
      Offset(x, n / 2),
      rad,
      Paint()
        ..color = i == 3 ? const Color(0xFFF4D35E) : const Color(0xFFF3F7F4),
    );
  }
  final img = await r.endRecording().toImage(1024, 1024);
  final b = await img.toByteData(format: ImageByteFormat.png);
  File(path).writeAsBytesSync(b!.buffer.asUint8List());
}

void main() => testWidgets(
  'ikon',
  (t) => t.runAsync(() async {
    await draw('assets/icon/icon.png', background: true, scale: 1.08);
    await draw('assets/icon/foreground.png', background: false, scale: .72);
  }),
);

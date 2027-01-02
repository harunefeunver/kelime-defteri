import 'package:material_ui/material_ui.dart';

/// Tahta ve tebeşir renkleri. Her çalışma bloğunun kendi tebeşiri var.
class Chalk {
  static const yellow = Color(0xFFF4D35E);
  static const blue = Color(0xFF8FC7EE);
  static const mint = Color(0xFFA3DDB4);
  static const pink = Color(0xFFF5A3B7);
  static const lilac = Color(0xFFC7B5F0);
  static const white = Color(0xFFF3F7F4);
  static const ink = Color(0xFF14251F);
}

class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.page,
    required this.surface,
    required this.board,
    required this.ink,
    required this.muted,
    required this.line,
    required this.danger,
  });
  final Color page, surface, board, ink, muted, line, danger;

  static const light = Palette(
    page: Color(0xFFEDF2EF),
    surface: Color(0xFFFFFFFF),
    board: Color(0xFF1D4D3F),
    ink: Chalk.ink,
    muted: Color(0xFF566860),
    line: Color(0xFFD0DAD5),
    danger: Color(0xFFB3263E),
  );
  static const dark = Palette(
    page: Color(0xFF0F1E19),
    surface: Color(0xFF192E26),
    board: Color(0xFF1F4A3D),
    ink: Color(0xFFE9F1ED),
    muted: Color(0xFFA0B3AA),
    line: Color(0xFF2F463D),
    danger: Color(0xFFF58FA0),
  );

  @override
  Palette copyWith() => this;
  @override
  Palette lerp(Palette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Andika, okuma yazma öğrenenler için tasarlandı: I, l, 1 karışmaz ve
/// fonetik işaretlerin tamamını içerir. İngilizce içerik hep bununla yazılır.
TextStyle reading(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w400,
  double height = 1.45,
}) {
  return TextStyle(
    fontFamily: 'Andika',
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
  );
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
  TextTheme get text => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.light ? Palette.light : Palette.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Palette.light.board,
        brightness: b,
      ).copyWith(
        primary: b == Brightness.light ? p.board : Chalk.mint,
        onPrimary: b == Brightness.light ? Chalk.white : Chalk.ink,
        surface: p.surface,
        onSurface: p.ink,
        onSurfaceVariant: p.muted,
        outline: p.muted,
        outlineVariant: p.line,
        error: p.danger,
        secondaryContainer: Chalk.yellow,
        onSecondaryContainer: Chalk.ink,
      );
  TextStyle t(double size, FontWeight w, [double h = 1.35, Color? c]) =>
      TextStyle(
        fontFamily: 'Gabarito',
        fontSize: size,
        fontWeight: w,
        height: h,
        letterSpacing: 0,
        color: c ?? p.ink,
      );
  final tt = TextTheme(
    headlineMedium: t(28, FontWeight.w700, 1.15),
    headlineSmall: t(23, FontWeight.w700, 1.2),
    titleLarge: t(20, FontWeight.w600, 1.25),
    titleMedium: t(17, FontWeight.w600, 1.3),
    titleSmall: t(15, FontWeight.w600, 1.3),
    bodyLarge: t(17, FontWeight.w400, 1.45),
    bodyMedium: t(15, FontWeight.w400, 1.45),
    bodySmall: t(13.5, FontWeight.w400, 1.4, p.muted),
    labelLarge: t(16, FontWeight.w600, 1.2),
    labelMedium: t(13, FontWeight.w500, 1.2),
    labelSmall: t(12, FontWeight.w500, 1.2),
  );

  return ThemeData(
    fontFamily: 'Gabarito',
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.page,
    textTheme: tt,
    extensions: [p],
    appBarTheme: AppBarTheme(
      backgroundColor: p.page,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: tt.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: tt.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: p.ink,
        side: BorderSide(color: p.muted),
        textStyle: tt.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: tt.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      labelStyle: tt.bodyMedium?.copyWith(color: p.muted),
      hintStyle: tt.bodyMedium?.copyWith(color: p.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.line),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surface,
      selectedColor: Chalk.yellow,
      checkmarkColor: Chalk.ink,
      side: BorderSide(color: p.line),
      labelStyle: tt.labelMedium,
      secondaryLabelStyle: tt.labelMedium?.copyWith(color: Chalk.ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Chalk.yellow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? Chalk.ink : p.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => tt.labelMedium!.copyWith(
          color: s.contains(WidgetState.selected) ? p.ink : p.muted,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.page,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: tt.bodyMedium?.copyWith(color: Chalk.white),
      backgroundColor: Chalk.ink,
    ),
  );
}

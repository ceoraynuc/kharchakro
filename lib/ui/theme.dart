import 'package:material_ui/material_ui.dart';

/// Monochrome palette. The header band and the amount screen are always
/// black; the content sheet follows the light / dark theme.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.header,
    required this.onHeader,
    required this.onHeaderMuted,
    required this.headerChip,
    required this.sheet,
    required this.card,
    required this.border,
    required this.text,
    required this.muted,
    required this.faint,
    required this.green,
    required this.red,
    required this.pillActive,
    required this.onPillActive,
  });

  final Color header;
  final Color onHeader;
  final Color onHeaderMuted;
  final Color headerChip;
  final Color sheet;
  final Color card;
  final Color border;
  final Color text;
  final Color muted;
  final Color faint;
  final Color green;
  final Color red;
  final Color pillActive;
  final Color onPillActive;

  static const dark = Palette(
    header: Color(0xFF000000),
    onHeader: Color(0xFFFFFFFF),
    onHeaderMuted: Color(0xFF8C8C91),
    headerChip: Color(0xFF1C1C1F),
    sheet: Color(0xFF0E0E10),
    card: Color(0xFF17171A),
    border: Color(0xFF27272B),
    text: Color(0xFFF5F5F5),
    muted: Color(0xFF8E8E93),
    faint: Color(0xFF5A5A60),
    green: Color(0xFF3DC48A),
    red: Color(0xFFFF6B6B),
    pillActive: Color(0xFFF2F2F2),
    onPillActive: Color(0xFF0A0A0A),
  );

  static const light = Palette(
    header: Color(0xFF000000),
    onHeader: Color(0xFFFFFFFF),
    onHeaderMuted: Color(0xFF8C8C91),
    headerChip: Color(0xFF1C1C1F),
    sheet: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFEAEAEA),
    text: Color(0xFF0A0A0A),
    muted: Color(0xFF8A8A8E),
    faint: Color(0xFFB8B8BC),
    green: Color(0xFF1E9E66),
    red: Color(0xFFD64545),
    pillActive: Color(0xFFFFFFFF),
    onPillActive: Color(0xFF0A0A0A),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      header: l(header, other.header),
      onHeader: l(onHeader, other.onHeader),
      onHeaderMuted: l(onHeaderMuted, other.onHeaderMuted),
      headerChip: l(headerChip, other.headerChip),
      sheet: l(sheet, other.sheet),
      card: l(card, other.card),
      border: l(border, other.border),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      faint: l(faint, other.faint),
      green: l(green, other.green),
      red: l(red, other.red),
      pillActive: l(pillActive, other.pillActive),
      onPillActive: l(onPillActive, other.onPillActive),
    );
  }
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

const fontFamily = 'PlusJakartaSans';

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme(
    brightness: b,
    primary: p.text,
    onPrimary: p.sheet,
    secondary: p.muted,
    onSecondary: p.sheet,
    error: p.red,
    onError: Colors.white,
    surface: p.sheet,
    onSurface: p.text,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: p.sheet,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    extensions: [p],
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.text),
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      showDragHandle: true,
      dragHandleColor: p.faint,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.sheet : p.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.text : p.card),
      trackOutlineColor: WidgetStateProperty.all(p.border),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      hintStyle: TextStyle(color: p.faint, fontWeight: FontWeight.w500),
      labelStyle: TextStyle(color: p.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.text, width: 1.4)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.red)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.red, width: 1.4)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.text,
      contentTextStyle: TextStyle(color: p.sheet, fontFamily: fontFamily, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}

/// The amount-entry / success / lock screens: always black.
ThemeData blackTheme() => buildTheme(Brightness.dark).copyWith(scaffoldBackgroundColor: Colors.black);

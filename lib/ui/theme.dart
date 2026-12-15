import 'dart:ui' show FontFeature, PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

/// Apple-style semantic colours (iOS system palette, monochrome accent).
///
/// Old names (`header`, `sheet`, `text`, `muted`…) are kept so every screen
/// reads from one place; new names follow UIKit (`label2`, `fill`,
/// `separator`, grouped backgrounds).
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.brightness,
    required this.bg,
    required this.card,
    required this.card2,
    required this.fill,
    required this.fill2,
    required this.separator,
    required this.text,
    required this.muted,
    required this.faint,
    required this.green,
    required this.red,
    required this.orange,
    required this.blue,
    required this.glass,
  });

  final Brightness brightness;

  /// systemGroupedBackground.
  final Color bg;

  /// secondarySystemGroupedBackground (cards, grouped rows).
  final Color card;

  /// tertiarySystemGroupedBackground (cards inside cards, sheets' rows).
  final Color card2;

  /// tertiarySystemFill / quaternary (buttons, chips, tracks).
  final Color fill;
  final Color fill2;
  final Color separator;

  /// label / secondaryLabel / tertiaryLabel.
  final Color text;
  final Color muted;
  final Color faint;
  final Color green;
  final Color red;
  final Color orange;
  final Color blue;

  /// Frosted material tint (nav bar, tab bar).
  final Color glass;

  bool get isDark => brightness == Brightness.dark;

  // ---- compatibility aliases used by older widgets ----
  Color get sheet => bg;
  Color get border => separator;
  Color get header => const Color(0xFF000000);
  Color get onHeader => Colors.white;
  Color get onHeaderMuted => const Color(0x99EBEBF5);
  Color get headerChip => const Color(0xFF1C1C1E);
  Color get pillActive => card;
  Color get onPillActive => text;

  static const dark = Palette(
    brightness: Brightness.dark,
    bg: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    card2: Color(0xFF2C2C2E),
    fill: Color(0x3D767680),
    fill2: Color(0x29767680),
    separator: Color(0x5C545458),
    text: Color(0xFFFFFFFF),
    muted: Color(0x99EBEBF5),
    faint: Color(0x4DEBEBF5),
    green: Color(0xFF30D158),
    red: Color(0xFFFF453A),
    orange: Color(0xFFFF9F0A),
    blue: Color(0xFF0A84FF),
    glass: Color(0xB31C1C1E),
  );

  static const light = Palette(
    brightness: Brightness.light,
    bg: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFF2F2F7),
    fill: Color(0x1F767680),
    fill2: Color(0x14747480),
    separator: Color(0x4A3C3C43),
    text: Color(0xFF000000),
    muted: Color(0x993C3C43),
    faint: Color(0x4D3C3C43),
    green: Color(0xFF34C759),
    red: Color(0xFFFF3B30),
    orange: Color(0xFFFF9500),
    blue: Color(0xFF007AFF),
    glass: Color(0xC7F9F9F9),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: l(bg, other.bg),
      card: l(card, other.card),
      card2: l(card2, other.card2),
      fill: l(fill, other.fill),
      fill2: l(fill2, other.fill2),
      separator: l(separator, other.separator),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      faint: l(faint, other.faint),
      green: l(green, other.green),
      red: l(red, other.red),
      orange: l(orange, other.orange),
      blue: l(blue, other.blue),
      glass: l(glass, other.glass),
    );
  }
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

/// Inter is the closest open-licence match to SF Pro.
const fontFamily = 'Inter';

/// Apple's type scale (Dynamic Type "Large" sizes) with Inter tracking.
class T {
  static const _f = fontFamily;
  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle largeTitle(Color c) => TextStyle(fontFamily: _f, fontSize: 34, height: 1.12, fontWeight: FontWeight.w700, letterSpacing: -0.9, color: c);
  static TextStyle title1(Color c) => TextStyle(fontFamily: _f, fontSize: 28, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -0.7, color: c);
  static TextStyle title2(Color c) => TextStyle(fontFamily: _f, fontSize: 22, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.45, color: c);
  static TextStyle title3(Color c) => TextStyle(fontFamily: _f, fontSize: 20, height: 1.25, fontWeight: FontWeight.w600, letterSpacing: -0.4, color: c);
  static TextStyle headline(Color c) => TextStyle(fontFamily: _f, fontSize: 17, height: 1.3, fontWeight: FontWeight.w600, letterSpacing: -0.35, color: c);
  static TextStyle body(Color c) => TextStyle(fontFamily: _f, fontSize: 17, height: 1.3, fontWeight: FontWeight.w400, letterSpacing: -0.35, color: c);
  static TextStyle callout(Color c) => TextStyle(fontFamily: _f, fontSize: 16, height: 1.3, fontWeight: FontWeight.w400, letterSpacing: -0.3, color: c);
  static TextStyle subhead(Color c) => TextStyle(fontFamily: _f, fontSize: 15, height: 1.33, fontWeight: FontWeight.w400, letterSpacing: -0.2, color: c);
  static TextStyle footnote(Color c) => TextStyle(fontFamily: _f, fontSize: 13, height: 1.35, fontWeight: FontWeight.w400, letterSpacing: -0.05, color: c);
  static TextStyle caption(Color c) => TextStyle(fontFamily: _f, fontSize: 12, height: 1.33, fontWeight: FontWeight.w400, letterSpacing: 0, color: c);
  static TextStyle caption2(Color c) => TextStyle(fontFamily: _f, fontSize: 11, height: 1.2, fontWeight: FontWeight.w500, letterSpacing: 0.05, color: c);

  /// Money: tabular figures so amounts don't jiggle.
  static TextStyle money(Color c, double size, {FontWeight weight = FontWeight.w600}) =>
      TextStyle(fontFamily: _f, fontSize: size, fontWeight: weight, letterSpacing: -size * 0.03, color: c, fontFeatures: tabular);
}

/// iOS-feeling scroll: bounce everywhere, no Android glow/stretch.
class AppleScrollBehavior extends MaterialScrollBehavior {
  const AppleScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  Set<PointerDeviceKind> get dragDevices => {...super.dragDevices, PointerDeviceKind.mouse, PointerDeviceKind.trackpad};
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme(
    brightness: b,
    primary: p.text,
    onPrimary: p.bg,
    secondary: p.muted,
    onSecondary: p.bg,
    error: p.red,
    onError: Colors.white,
    surface: p.card,
    onSurface: p.text,
  );
  final base = ThemeData(brightness: b, fontFamily: fontFamily);
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    fontFamily: fontFamily,
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text, fontFamily: fontFamily),
    scaffoldBackgroundColor: p.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    extensions: [p],
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.text, selectionColor: p.blue.withValues(alpha: 0.35), selectionHandleColor: p.blue),
    dividerTheme: DividerThemeData(color: p.separator, thickness: 0.5, space: 0.5),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.isDark ? p.card : p.bg,
      modalBarrierColor: Colors.black.withValues(alpha: 0.4),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      showDragHandle: true,
      dragHandleColor: p.faint,
      dragHandleSize: const Size(36, 5),
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      hintStyle: T.body(p.faint),
      labelStyle: T.body(p.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.red),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.isDark ? const Color(0xFF2C2C2E) : const Color(0xFF1C1C1E),
      contentTextStyle: T.subhead(Colors.white).copyWith(fontWeight: FontWeight.w600),
      shape: const StadiumBorder(),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(24, 0, 24, 110),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: p.card,
      headerBackgroundColor: p.card,
      headerForegroundColor: p.text,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.isDark ? const Color(0xFF2C2C2E) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: T.body(p.text),
      elevation: 8,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.text, linearTrackColor: p.fill),
  );
}

/// The amount-entry / success / lock screens: always black.
ThemeData blackTheme() => buildTheme(Brightness.dark).copyWith(scaffoldBackgroundColor: Colors.black);

import 'package:material_ui/material_ui.dart';

/// Odometer-style text: every digit rolls to its new value; other characters
/// fade. Digits are keyed from the right so new leading digits slide in.
class RollingNumber extends StatelessWidget {
  const RollingNumber(this.text, {super.key, required this.style, this.duration = const Duration(milliseconds: 700)});
  final String text;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final s = style.copyWith(fontFeatures: const [FontFeature.tabularFigures()], height: 1.15);
    final chars = text.split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < chars.length; i++)
          _isDigit(chars[i])
              ? _Digit(key: ValueKey('d${chars.length - i}'), digit: int.parse(chars[i]), style: s, duration: duration)
              : Text(chars[i], key: ValueKey('c${chars.length - i}${chars[i]}'), style: s),
      ],
    );
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
}

class _Digit extends StatelessWidget {
  const _Digit({super.key, required this.digit, required this.style, required this.duration});
  final int digit;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final tp = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final h = tp.height;
    final w = tp.width;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: digit.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: w,
        height: h,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: h * 10,
            child: Transform.translate(
              offset: Offset(0, -v * h),
              child: Column(
                children: [
                  for (var d = 0; d < 10; d++)
                    SizedBox(
                      height: h,
                      child: Text('$d', style: style),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Amount text where each newly typed character pops up from below.
class PopInAmount extends StatelessWidget {
  const PopInAmount(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final chars = text.split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [for (var i = 0; i < chars.length; i++) _PopChar(key: ValueKey('$i${chars[i]}'), char: chars[i], style: style)],
    );
  }
}

class _PopChar extends StatefulWidget {
  const _PopChar({super.key, required this.char, required this.style});
  final String char;
  final TextStyle style;

  @override
  State<_PopChar> createState() => _PopCharState();
}

class _PopCharState extends State<_PopChar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 280))..forward();
  late final _a = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, child) => Opacity(
      opacity: _c.value,
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - _a.value)),
        child: Transform.scale(scale: 0.6 + 0.4 * _a.value, child: child),
      ),
    ),
    child: Text(widget.char, style: widget.style),
  );
}

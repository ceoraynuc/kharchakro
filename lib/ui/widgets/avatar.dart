import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Original generated avatar: a soft two-tone gradient disc with a ring
/// motif and the person's initials. Deterministic per name.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.size = 48, this.heroTag});
  final String name;
  final double size;
  final Object? heroTag;

  static const _tones = [
    (Color(0xFFD9D4CC), Color(0xFF8E857A)), // stone
    (Color(0xFFCAD3DB), Color(0xFF6F7E8C)), // slate
    (Color(0xFFD3DBCC), Color(0xFF7D8A70)), // sage
    (Color(0xFFE2D0CC), Color(0xFF9A7A72)), // clay
    (Color(0xFFD6D0E0), Color(0xFF7E7490)), // lilac grey
    (Color(0xFFE6DFC9), Color(0xFF9C8F63)), // sand
    (Color(0xFFCFE0DC), Color(0xFF6A8C85)), // mist
    (Color(0xFFDCDCDC), Color(0xFF6E6E6E)), // graphite
  ];

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final h = name.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff);
    final (light, dark) = _tones[h % _tones.length];
    final angle = (h % 360) * math.pi / 180;
    final w = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [light, dark],
          begin: Alignment(math.cos(angle), math.sin(angle)),
          end: Alignment(-math.cos(angle), -math.sin(angle)),
        ),
      ),
      child: CustomPaint(
        painter: _RingPainter(h),
        child: Center(
          child: Text(
            initialsOf(name),
            style: TextStyle(color: const Color(0xFF111111), fontWeight: FontWeight.w800, fontSize: size * 0.34, letterSpacing: -0.5),
          ),
        ),
      ),
    );
    if (heroTag == null) return w;
    return Hero(tag: heroTag!, child: w);
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r + r * 0.55 * math.cos(seed % 7.0), r + r * 0.55 * math.sin(seed % 5.0));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.04
      ..color = const Color(0x33FFFFFF);
    canvas.save();
    canvas.clipPath(Path()..addOval(Offset.zero & size));
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(c, r * 0.32 * i, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.seed != seed;
}

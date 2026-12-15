import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/balances.dart';
import '../../services/feedback.dart';
import '../theme.dart';
import 'kit.dart';

export 'kit.dart';

/// Back-compat wrapper; new code uses [Tappable].
class Pressable extends StatelessWidget {
  const Pressable({super.key, required this.child, this.onTap, this.sfx = Sfx.tap, this.scale = 0.96, this.semanticLabel});
  final Widget child;
  final VoidCallback? onTap;
  final Sfx? sfx;
  final double scale;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Tappable(onTap: onTap, sfx: sfx, scale: scale, semanticLabel: semanticLabel, child: child);
}

/// Round nav button (kept name for older screens).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, this.onTap, this.size = 40, this.onDark = false, this.tooltip, this.filled = false});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final bool onDark;
  final String? tooltip;
  final bool filled;

  @override
  Widget build(BuildContext context) => NavCircle(icon: icon, onTap: onTap, tooltip: tooltip, size: size, dark: onDark, filled: filled);
}

/// Labelled round action (Wallet / Contacts style).
class RoundAction extends StatelessWidget {
  const RoundAction({super.key, required this.icon, required this.label, required this.onTap, this.width = 80});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tappable(
      onTap: onTap,
      semanticLabel: label,
      scale: 0.9,
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.card,
                boxShadow: p.isDark ? null : const [BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4))],
              ),
              child: Icon(icon, size: 24, color: p.text),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.caption(p.text).copyWith(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// Back-compat: bold section title.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SectionTitle(title, action: action, onAction: onAction);
}

/// Pending / Overdue / Partly paid / Paid capsule.
class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final DebtStatus status;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (label, color) = switch (status) {
      DebtStatus.pending => ('Pending', p.muted),
      DebtStatus.partial => ('Partly paid', p.orange),
      DebtStatus.overdue => ('Overdue', p.red),
      DebtStatus.paid => ('Paid', p.green),
    };
    final neutral = status == DebtStatus.pending;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(color: neutral ? p.fill : color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: T.caption2(color).copyWith(fontWeight: FontWeight.w600)),
    );
  }
}

/// Calendar-icon style date (month caps over a big day).
class DateBadge extends StatelessWidget {
  const DateBadge(this.date, {super.key, this.alert = false});
  final DateTime date;
  final bool alert;
  static const _m = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: 44,
      height: 46,
      decoration: BoxDecoration(color: p.isDark ? p.card2 : p.card2, borderRadius: BorderRadius.circular(11)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_m[date.month - 1], style: T.caption2(alert ? p.red : p.muted).copyWith(fontWeight: FontWeight.w700, fontSize: 10, letterSpacing: 0.4)),
          Text('${date.day}', style: T.money(alert ? p.red : p.text, 19, weight: FontWeight.w600).copyWith(height: 1.1)),
        ],
      ),
    );
  }
}

/// Back-compat full-width capsule button.
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, this.onTap, this.loading = false, this.inverted = false, this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool inverted;
  final IconData? icon;

  @override
  Widget build(BuildContext context) =>
      AppleButton(label: label, onTap: onTap, loading: loading, icon: icon, kind: inverted ? ButtonKind.tinted : ButtonKind.filled);
}

/// Fades + rises a child in, delayed by its index (staggered lists).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.offset = 14});
  final Widget child;
  final int index;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final _a = CurvedAnimation(parent: _c, curve: Curves.easeOutQuart);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 35 * math.min(widget.index, 10)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(offset: Offset(0, widget.offset * (1 - _a.value)), child: child),
    ),
    child: widget.child,
  );
}

/// Animated empty state: a wallet with coins floating above it (original).
class EmptyState extends StatefulWidget {
  const EmptyState({super.key, required this.title, required this.subtitle, this.action, this.onAction});
  final String title;
  final String subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  State<EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<EmptyState> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 26),
      child: Column(
        children: [
          SizedBox(
            width: 120,
            height: 96,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => CustomPaint(painter: _WalletPainter(_c.value, p)),
            ),
          ),
          const SizedBox(height: 14),
          Text(widget.title, textAlign: TextAlign.center, style: T.title3(p.text)),
          const SizedBox(height: 6),
          Text(widget.subtitle, textAlign: TextAlign.center, style: T.subhead(p.muted)),
          if (widget.action != null) ...[const SizedBox(height: 18), AppleButton(label: widget.action!, onTap: widget.onAction, expand: false, height: 44)],
        ],
      ),
    );
  }
}

class _WalletPainter extends CustomPainter {
  _WalletPainter(this.t, this.p);
  final double t;
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final s = math.sin(phase * math.pi);
      final y = h * 0.42 - s * 30;
      final x = w * (0.32 + i * 0.18);
      canvas.drawCircle(Offset(x, y), 8.5, Paint()..color = p.text.withValues(alpha: 0.12 + 0.55 * s));
    }
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.12, h * 0.46, w * 0.76, h * 0.5), const Radius.circular(16));
    canvas.drawRRect(body, Paint()..color = p.card);
    canvas.drawRRect(
      body,
      Paint()
        ..color = p.text.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final flap = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.58, h * 0.6, w * 0.34, h * 0.2), const Radius.circular(9));
    canvas.drawRRect(flap, Paint()..color = p.text);
    canvas.drawCircle(Offset(w * 0.66, h * 0.7), 3.2, Paint()..color = p.card);
  }

  @override
  bool shouldRepaint(_WalletPainter old) => old.t != t || old.p != p;
}

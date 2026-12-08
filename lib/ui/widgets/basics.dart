import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/balances.dart';
import '../../services/feedback.dart';
import '../theme.dart';

/// Shrinks a little while pressed, plays a tap sound + haptic.
class Pressable extends ConsumerStatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.sfx = Sfx.tap, this.scale = 0.95, this.semanticLabel});
  final Widget child;
  final VoidCallback? onTap;
  final Sfx? sfx;
  final double scale;
  final String? semanticLabel;

  @override
  ConsumerState<Pressable> createState() => _PressableState();
}

class _PressableState extends ConsumerState<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      enabled: enabled,
      // With an explicit label, don't also read out the child's text.
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                if (widget.sfx != null) ref.read(feedbackProvider).play(widget.sfx!);
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Round button with a thin border (search, +, QR style buttons).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, this.onTap, this.size = 44, this.onDark = false, this.tooltip});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final bool onDark;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      semanticLabel: tooltip,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onDark ? p.headerChip : p.card,
          border: Border.all(color: onDark ? const Color(0xFF2C2C30) : p.border),
        ),
        child: Icon(icon, size: size * 0.45, color: onDark ? p.onHeader : p.text),
      ),
    );
  }
}

/// Labelled round action (To bank / Split bill style).
class RoundAction extends StatelessWidget {
  const RoundAction({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: SizedBox(
        width: 78,
        child: Column(children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(shape: BoxShape.circle, color: p.card, border: Border.all(color: p.border)),
            child: Icon(icon, size: 23, color: p.text),
          ),
          const SizedBox(height: 8),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text)),
        ]),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Row(children: [
        Expanded(child: Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.text, letterSpacing: -0.3))),
        if (action != null)
          Pressable(onTap: onAction, child: Text(action!, style: TextStyle(fontSize: 13.5, color: p.muted, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// Pending / Overdue / Partial / Paid pill.
class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final DebtStatus status;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (label, icon, color) = switch (status) {
      DebtStatus.pending => ('Pending', Icons.schedule_rounded, p.muted),
      DebtStatus.partial => ('Partly paid', Icons.timelapse_rounded, p.muted),
      DebtStatus.overdue => ('Overdue', Icons.error_outline_rounded, p.red),
      DebtStatus.paid => ('Paid', Icons.check_rounded, p.green),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.45))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }
}

/// "NOV / 12" badge used on the Scheduled card.
class DateBadge extends StatelessWidget {
  const DateBadge(this.date, {super.key, this.alert = false});
  final DateTime date;
  final bool alert;
  static const _m = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: 46,
      height: 50,
      decoration: BoxDecoration(
        color: alert ? p.red.withValues(alpha: 0.1) : p.text.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: alert ? p.red.withValues(alpha: 0.35) : p.border),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(_m[date.month - 1], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: alert ? p.red : p.muted, letterSpacing: 0.6)),
        Text('${date.day}', style: TextStyle(fontSize: 19, height: 1.1, fontWeight: FontWeight.w800, color: alert ? p.red : p.text)),
      ]),
    );
  }
}

/// Full-width pill button.
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, this.onTap, this.loading = false, this.inverted = false, this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool inverted;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = inverted ? Colors.transparent : p.text;
    final fg = inverted ? p.text : p.sheet;
    return Pressable(
      onTap: loading ? null : onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 56,
        decoration: BoxDecoration(
          color: onTap == null && !inverted ? bg.withValues(alpha: 0.4) : bg,
          borderRadius: BorderRadius.circular(30),
          border: inverted ? Border.all(color: p.border) : null,
        ),
        alignment: Alignment.center,
        child: loading
            ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 19, color: fg), const SizedBox(width: 8)],
                Text(label, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
              ]),
      ),
    );
  }
}

/// Fades + slides a child in, delayed by its index (staggered lists).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.offset = 18});
  final Widget child;
  final int index;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 40 * math.min(widget.index, 10)), () {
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

/// Original animated empty state: a wallet with coins bobbing above it.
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
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      child: Column(children: [
        SizedBox(
          width: 140,
          height: 110,
          child: AnimatedBuilder(animation: _c, builder: (_, _) => CustomPaint(painter: _WalletPainter(_c.value, p))),
        ),
        const SizedBox(height: 14),
        Text(widget.title, textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.text)),
        const SizedBox(height: 6),
        Text(widget.subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: p.muted, height: 1.4)),
        if (widget.action != null) ...[
          const SizedBox(height: 16),
          Pressable(
            onTap: widget.onAction,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(color: p.text, borderRadius: BorderRadius.circular(30)),
              child: Text(widget.action!, style: TextStyle(color: p.sheet, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ]),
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
    // coins
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final y = h * 0.42 - math.sin(phase * math.pi) * 34;
      final x = w * (0.32 + i * 0.18);
      final op = math.sin(phase * math.pi).clamp(0.0, 1.0);
      final paint = Paint()..color = p.text.withValues(alpha: 0.15 + 0.6 * op);
      canvas.drawCircle(Offset(x, y), 9, paint);
      canvas.drawCircle(Offset(x, y), 5, Paint()..color = p.sheet.withValues(alpha: 0.5 * op)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    }
    // wallet body
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.14, h * 0.45, w * 0.72, h * 0.5), const Radius.circular(16));
    canvas.drawRRect(body, Paint()..color = p.card);
    canvas.drawRRect(body, Paint()..color = p.text.withValues(alpha: 0.85)..style = PaintingStyle.stroke..strokeWidth = 2.2);
    // flap
    final flap = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.56, h * 0.6, w * 0.34, h * 0.2), const Radius.circular(9));
    canvas.drawRRect(flap, Paint()..color = p.text);
    canvas.drawCircle(Offset(w * 0.64, h * 0.7), 3.4, Paint()..color = p.sheet);
  }

  @override
  bool shouldRepaint(_WalletPainter old) => old.t != t || old.p != p;
}

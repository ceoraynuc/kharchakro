import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/feedback.dart';
import '../theme.dart';
import 'kit.dart';

/// 1–9, ., 0, ⌫ keypad (Apple Cash style: no key outlines, big light digits).
/// Emits '0'..'9', '.', 'back'.
class Keypad extends StatelessWidget {
  const Keypad({super.key, required this.onKey, this.showDot = true, this.color = Colors.white, this.circles = false});
  final ValueChanged<String> onKey;
  final bool showDot;
  final Color color;

  /// Round passcode-style keys (lock screen / PIN).
  final bool circles;

  static const _letters = {'2': 'ABC', '3': 'DEF', '4': 'GHI', '5': 'JKL', '6': 'MNO', '7': 'PQRS', '8': 'TUV', '9': 'WXYZ'};

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', 'back'];
    return LayoutBuilder(
      builder: (context, c) {
        final rowH = (c.maxHeight.isFinite ? c.maxHeight / 4 : 64.0).clamp(46.0, 86.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < 4; r++)
              SizedBox(
                height: rowH,
                child: Row(
                  children: [
                    for (final k in keys.sublist(r * 3, r * 3 + 3))
                      Expanded(
                        child: (k == '.' && !showDot)
                            ? const SizedBox()
                            : Tappable(
                                sfx: Sfx.key,
                                scale: 0.86,
                                semanticLabel: k == 'back' ? 'Delete' : k,
                                onTap: () => onKey(k),
                                child: Center(child: circles && k != 'back' ? _circle(k, rowH) : _plain(k)),
                              ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _plain(String k) => k == 'back'
      ? Icon(CupertinoIcons.delete_left, color: color, size: 26)
      : Text(
          k,
          style: TextStyle(fontFamily: fontFamily, color: color, fontSize: 30, fontWeight: FontWeight.w400, letterSpacing: -0.5),
        );

  Widget _circle(String k, double rowH) {
    final d = (rowH - 10).clamp(60.0, 78.0);
    return Container(
      width: d,
      height: d,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x40767680)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            k,
            style: TextStyle(fontFamily: fontFamily, color: color, fontSize: 32, fontWeight: FontWeight.w400, height: 1.05),
          ),
          if (_letters[k] != null)
            Text(
              _letters[k]!,
              style: TextStyle(fontFamily: fontFamily, color: color, fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 1.6),
            ),
        ],
      ),
    );
  }
}

/// "Slide to send" control. Drag the knob to the end; it then collapses
/// into a loader while [onConfirm] runs.
class SlideToConfirm extends ConsumerStatefulWidget {
  const SlideToConfirm({super.key, required this.label, required this.onConfirm, this.enabled = true});
  final String label;
  final Future<void> Function() onConfirm;
  final bool enabled;

  @override
  ConsumerState<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends ConsumerState<SlideToConfirm> with TickerProviderStateMixin {
  double _drag = 0; // 0..1
  bool _busy = false;
  bool _tickedHalf = false;
  late final _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final _collapse = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));
  late final _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  double _from = 0;

  @override
  void initState() {
    super.initState();
    _back.addListener(() => setState(() => _drag = (_from * (1 - Curves.easeOutBack.transform(_back.value))).clamp(0.0, 1.0)));
  }

  @override
  void dispose() {
    _back.dispose();
    _collapse.dispose();
    _spin.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _drag = 1;
    });
    HapticFeedback.mediumImpact();
    ref.read(feedbackProvider).play(Sfx.tap);
    _spin.repeat();
    await _collapse.forward();
    try {
      await widget.onConfirm();
    } finally {
      if (mounted) {
        _spin.stop();
        _collapse.reset();
        setState(() {
          _busy = false;
          _drag = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const h = 64.0;
    const knob = 54.0;
    return LayoutBuilder(
      builder: (context, c) {
        final full = c.maxWidth;
        final travel = full - knob - 10;
        return AnimatedBuilder(
          animation: Listenable.merge([_collapse, _spin]),
          builder: (context, _) {
            final k = Curves.easeInOutCubic.transform(_collapse.value);
            final width = full - (full - 124) * k;
            return Center(
              child: Semantics(
                button: true,
                label: '${widget.label}. Double tap to confirm.',
                onTap: widget.enabled ? _confirm : null,
                child: Container(
                  width: width,
                  height: h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(h / 2),
                    color: const Color(0xFF1C1C1E),
                    border: Border.all(color: const Color(0x14FFFFFF), width: 0.5),
                  ),
                  child: k > 0.05
                      ? Center(
                          child: _Loader(t: _spin.value, opacity: k),
                        )
                      : Stack(
                          children: [
                            // progress fill behind the knob
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: knob + 10 + travel * _drag,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.07 + 0.1 * _drag),
                                  borderRadius: BorderRadius.circular(h / 2),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Center(
                                child: Opacity(
                                  opacity: (1 - _drag * 1.7).clamp(0.0, 1.0) * (widget.enabled ? 1 : 0.4),
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: knob),
                                    child: _Shimmer(text: widget.label),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 5 + travel * _drag,
                              top: 5,
                              child: GestureDetector(
                                onHorizontalDragStart: !widget.enabled || _busy ? null : (_) => HapticFeedback.selectionClick(),
                                onHorizontalDragUpdate: !widget.enabled || _busy
                                    ? null
                                    : (d) {
                                        setState(() => _drag = (_drag + d.delta.dx / travel).clamp(0.0, 1.0));
                                        if (_drag > 0.5 && !_tickedHalf) {
                                          _tickedHalf = true;
                                          HapticFeedback.selectionClick();
                                        } else if (_drag < 0.5) {
                                          _tickedHalf = false;
                                        }
                                      },
                                onHorizontalDragEnd: !widget.enabled || _busy
                                    ? null
                                    : (_) {
                                        if (_drag > 0.82) {
                                          _confirm();
                                        } else {
                                          _from = _drag;
                                          _back.forward(from: 0);
                                        }
                                      },
                                child: Container(
                                  key: const ValueKey('slide-knob'),
                                  width: knob,
                                  height: knob,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: widget.enabled ? Colors.white : const Color(0xFF3A3A3C),
                                    boxShadow: widget.enabled ? const [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3))] : null,
                                  ),
                                  child: Icon(CupertinoIcons.arrow_right, color: widget.enabled ? Colors.black : const Color(0xFF8E8E93), size: 22),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _Loader extends StatelessWidget {
  const _Loader({required this.t, required this.opacity});
  final double t;
  final double opacity;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: opacity,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Builder(
            builder: (_) {
              final phase = ((t * 3) - i * 0.35) % 3;
              final s = phase < 1 ? (1 - (phase - 0.5).abs() * 2) : 0.0;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 8 + 5 * s,
                height: 8 + 5 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.4 + 0.6 * s),
                ),
              );
            },
          ),
      ],
    ),
  );
}

/// Label with the classic "slide to unlock" light sweep.
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.text});
  final String text;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(
        colors: const [Color(0xFF636366), Color(0xFFF2F2F7), Color(0xFF636366)],
        stops: [(_c.value - 0.2).clamp(0.0, 1.0), _c.value, (_c.value + 0.2).clamp(0.0, 1.0)],
      ).createShader(r),
      child: child,
    ),
    child: Text(widget.text, style: T.headline(Colors.white).copyWith(fontWeight: FontWeight.w500)),
  );
}

/// Back-compat alias for the iOS segmented control.
class SegmentedToggle extends StatelessWidget {
  const SegmentedToggle({super.key, required this.labels, required this.icons, required this.index, required this.onChanged});
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => AppleSegmented(labels: labels, index: index, onChanged: onChanged);
}

/// Capsule chip for categories / methods. Selected chips are filled.
class ChoiceChipPill extends StatelessWidget {
  const ChoiceChipPill({super.key, required this.label, required this.selected, required this.onTap, this.icon, this.dark = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final p = dark ? Palette.dark : context.pal;
    final bg = selected ? p.text : (dark ? const Color(0xFF1C1C1E) : p.card);
    final fg = selected ? (p.isDark ? Colors.black : Colors.white) : p.text;
    return Tappable(
      onTap: onTap,
      sfx: Sfx.key,
      semanticLabel: label,
      scale: 0.93,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 6)],
            Text(label, style: T.subhead(fg).copyWith(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

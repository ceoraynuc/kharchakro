import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/feedback.dart';
import '../theme.dart';
import 'basics.dart';

/// 1–9, ., 0, ⌫ keypad (white on black). Emits '0'..'9', '.', 'back'.
class Keypad extends StatelessWidget {
  const Keypad({super.key, required this.onKey, this.showDot = true, this.color = Colors.white});
  final ValueChanged<String> onKey;
  final bool showDot;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', 'back'];
    return LayoutBuilder(builder: (context, c) {
      final rowH = (c.maxHeight.isFinite ? c.maxHeight / 4 : 60.0).clamp(44.0, 66.0);
      return Column(mainAxisSize: MainAxisSize.min, children: [
        for (var r = 0; r < 4; r++)
          SizedBox(
            height: rowH,
            child: Row(children: [
              for (var k in keys.sublist(r * 3, r * 3 + 3))
                Expanded(
                  child: (k == '.' && !showDot)
                      ? const SizedBox()
                      : Pressable(
                          sfx: Sfx.key,
                          scale: 0.82,
                          semanticLabel: k == 'back' ? 'Delete' : k,
                          onTap: () => onKey(k),
                          child: Center(
                            child: k == 'back'
                                ? Icon(Icons.backspace_outlined, color: color, size: 22)
                                : Text(k, style: TextStyle(color: color, fontSize: 26, fontWeight: FontWeight.w400)),
                          ),
                        ),
                ),
            ]),
          ),
      ]);
    });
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
  late final _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
  late final _collapse = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  double _from = 0;

  @override
  void initState() {
    super.initState();
    _back.addListener(() => setState(() => _drag = _from * (1 - Curves.easeOutBack.transform(_back.value)).clamp(0.0, 1.0)));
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
    const h = 60.0;
    const knob = 50.0;
    return LayoutBuilder(builder: (context, c) {
      final full = c.maxWidth;
      final travel = full - knob - 10;
      return AnimatedBuilder(
        animation: Listenable.merge([_collapse, _spin]),
        builder: (context, _) {
          final k = Curves.easeInOutCubic.transform(_collapse.value);
          final width = full - (full - 120) * k;
          return Center(
            child: Semantics(
              button: true,
              label: '${widget.label}. Double tap to confirm.',
              onTap: widget.enabled ? _confirm : null,
              child: Container(
                width: width,
                height: h,
                decoration: BoxDecoration(color: const Color(0xFF161618), borderRadius: BorderRadius.circular(h / 2)),
                child: k > 0.05
                    ? Center(child: _Loader(t: _spin.value, opacity: k))
                    : Stack(children: [
                        Positioned.fill(
                          child: Center(
                            child: Opacity(
                              opacity: (1 - _drag * 1.6).clamp(0.0, 1.0) * (widget.enabled ? 1 : 0.4),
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
                            onHorizontalDragUpdate: !widget.enabled || _busy
                                ? null
                                : (d) => setState(() => _drag = (_drag + d.delta.dx / travel).clamp(0.0, 1.0)),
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
                                gradient: LinearGradient(
                                  colors: widget.enabled ? const [Color(0xFFE8E6E3), Color(0xFFA8A6A3)] : const [Color(0xFF444444), Color(0xFF333333)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF111111)),
                            ),
                          ),
                        ),
                      ]),
              ),
            ),
          );
        },
      );
    });
  }
}

class _Loader extends StatelessWidget {
  const _Loader({required this.t, required this.opacity});
  final double t;
  final double opacity;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Builder(builder: (_) {
              final phase = ((t * 3) - i * 0.35) % 3;
              final s = phase < 1 ? (1 - (phase - 0.5).abs() * 2) : 0.0;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 9 + 5 * s,
                height: 9 + 5 * s,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.45 + 0.55 * s)),
              );
            }),
        ]),
      );
}

/// Label with a soft light sweep across it.
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.text});
  final String text;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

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
            colors: const [Color(0xFF6E6E73), Color(0xFFE5E5E5), Color(0xFF6E6E73)],
            stops: [(_c.value - 0.25).clamp(0.0, 1.0), _c.value, (_c.value + 0.25).clamp(0.0, 1.0)],
          ).createShader(r),
          child: child,
        ),
        child: Text(widget.text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Colors.white)),
      );
}

/// Two-option toggle with a white pill that slides between them.
class SegmentedToggle extends StatelessWidget {
  const SegmentedToggle({super.key, required this.labels, required this.icons, required this.index, required this.onChanged});
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.headerChip, borderRadius: BorderRadius.circular(26)),
      child: Stack(children: [
        AnimatedAlign(
          alignment: Alignment(labels.length == 1 ? 0 : -1 + 2 * index / (labels.length - 1), 0),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutBack,
          child: FractionallySizedBox(
            widthFactor: 1 / labels.length,
            heightFactor: 1,
            child: DecoratedBox(decoration: BoxDecoration(color: p.pillActive, borderRadius: BorderRadius.circular(22))),
          ),
        ),
        Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Pressable(
                scale: 0.97,
                semanticLabel: labels[i],
                onTap: () => onChanged(i),
                child: Center(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 250),
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: i == index ? p.onPillActive : p.onHeaderMuted,
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icons[i], size: 17, color: i == index ? p.onPillActive : p.onHeaderMuted),
                      const SizedBox(width: 6),
                      Text(labels[i]),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// Floating black navigation pill; the active tab sits in a light circle.
class NavPill extends StatelessWidget {
  const NavPill({super.key, required this.index, required this.onChanged, required this.icons, required this.labels});
  final int index;
  final ValueChanged<int> onChanged;
  final List<IconData> icons;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    const itemW = 54.0;
    final n = icons.length;
    return Container(
      height: 66,
      width: itemW * n + 22,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B0C),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: const Color(0xFF242427)),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Stack(children: [
        AnimatedPositioned(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          left: index * itemW,
          top: 0,
          bottom: 0,
          width: itemW,
          child: Center(
            child: Container(width: 52, height: 52, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFF1F1F1))),
          ),
        ),
        Row(children: [
          for (var i = 0; i < n; i++)
            SizedBox(
              width: itemW,
              child: Pressable(
                semanticLabel: labels[i],
                onTap: () => onChanged(i),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Icon(icons[i], key: ValueKey('$i${i == index}'), size: 23, color: i == index ? const Color(0xFF0A0A0A) : const Color(0xFF8E8E93)),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// Pill chip used for categories / methods. Selected chips are filled.
class ChoiceChipPill extends StatelessWidget {
  const ChoiceChipPill({super.key, required this.label, required this.selected, required this.onTap, this.icon, this.dark = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = dark ? (selected ? const Color(0xFFE9E7E4) : const Color(0xFF161618)) : (selected ? p.text : p.card);
    final fg = dark ? (selected ? const Color(0xFF0A0A0A) : const Color(0xFFDADADA)) : (selected ? p.sheet : p.text);
    final border = dark ? (selected ? const Color(0xFFE9E7E4) : const Color(0xFF26262A)) : (selected ? p.text : p.border);
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30), border: Border.all(color: border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
          Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13.5)),
        ]),
      ),
    );
  }
}

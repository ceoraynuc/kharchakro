import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoAlertDialog, CupertinoDialogAction, CupertinoIcons, CupertinoSwitch, showCupertinoDialog;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/feedback.dart';
import '../theme.dart';

/// Frosted glass: blur + translucent tint (UIKit "material").
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = BorderRadius.zero, this.tint, this.blur = 28, this.border = false});
  final Widget child;
  final BorderRadius radius;
  final Color? tint;
  final double blur;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tint ?? p.glass,
            borderRadius: radius,
            border: border ? Border.all(color: p.isDark ? const Color(0x1FFFFFFF) : const Color(0x14000000), width: 0.5) : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A page with an iOS large title that collapses into a frosted inline
/// navigation bar as you scroll.
class LargeTitlePage extends StatefulWidget {
  const LargeTitlePage({
    super.key,
    required this.title,
    required this.slivers,
    this.eyebrow,
    this.actions = const [],
    this.showBack = false,
    this.backLabel,
    this.bottomPadding = 120,
    this.titleTrailing,
    this.largeTitle = true,
  });

  /// False hides the large title (the inline title still fades in on scroll).
  final bool largeTitle;

  final String title;

  /// Small line above the large title (e.g. today's date).
  final String? eyebrow;
  final List<Widget> slivers;
  final List<Widget> actions;
  final bool showBack;
  final String? backLabel;
  final double bottomPadding;
  final Widget? titleTrailing;

  @override
  State<LargeTitlePage> createState() => _LargeTitlePageState();
}

class _LargeTitlePageState extends State<LargeTitlePage> {
  final _offset = ValueNotifier<double>(0);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final top = MediaQuery.paddingOf(context).top;
    const barH = 52.0;
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (n) {
        if (n.depth == 0 && n.metrics.axis == Axis.vertical) _offset.value = n.metrics.pixels;
        return false;
      },
      child: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: top + barH)),
              if (widget.largeTitle)
                SliverToBoxAdapter(
                  child: ValueListenableBuilder<double>(
                    valueListenable: _offset,
                    builder: (context, o, child) {
                      // Large title grows a little on pull-down, like UIKit.
                      final scale = o < 0 ? (1 + (-o / 600)).clamp(1.0, 1.12) : 1.0;
                      return Transform.scale(scale: scale, alignment: Alignment.centerLeft, child: child);
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.eyebrow != null)
                            Text(widget.eyebrow!.toUpperCase(), style: T.footnote(p.muted).copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.2)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.largeTitle(p.text)),
                              ),
                              if (widget.titleTrailing != null) widget.titleTrailing!,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ...widget.slivers,
              SliverToBoxAdapter(child: SizedBox(height: widget.bottomPadding)),
            ],
          ),
          // inline bar
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: ValueListenableBuilder<double>(
              valueListenable: _offset,
              builder: (context, o, _) {
                final t = widget.largeTitle ? ((o - 34) / 22).clamp(0.0, 1.0) : ((o - 120) / 40).clamp(0.0, 1.0);
                final bar = SizedBox(
                  height: top + barH,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(8, top, 12, 0),
                    child: Row(
                      children: [
                        if (widget.showBack) BackPill(label: widget.backLabel) else const SizedBox(width: 8),
                        Expanded(
                          child: Opacity(
                            opacity: t,
                            child: Text(widget.title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.headline(p.text)),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < widget.actions.length; i++) ...[if (i > 0) const SizedBox(width: 10), widget.actions[i]],
                          ],
                        ),
                        if (widget.actions.isEmpty && widget.showBack) const SizedBox(width: 44),
                      ],
                    ),
                  ),
                );
                return Stack(
                  children: [
                    Positioned.fill(
                      child: Opacity(
                        opacity: t,
                        child: Glass(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(height: 0.5, color: p.separator),
                          ),
                        ),
                      ),
                    ),
                    bar,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// "‹ Back" in a glass circle, like iOS 26.
class BackPill extends StatelessWidget {
  const BackPill({super.key, this.label, this.onTap, this.dark = false});
  final String? label;
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) =>
      NavCircle(icon: CupertinoIcons.chevron_back, tooltip: 'Back', dark: dark, onTap: onTap ?? () => Navigator.of(context).maybePop());
}

/// Round glass button for nav bars (search, +, back, more).
class NavCircle extends StatelessWidget {
  const NavCircle({super.key, required this.icon, this.onTap, this.tooltip, this.filled = false, this.dark = false, this.size = 40});
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool filled;
  final bool dark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = dark ? Palette.dark : context.pal;
    final bg = filled ? p.text : (dark ? const Color(0xFF1C1C1E) : p.card);
    final fg = filled ? (p.isDark ? Colors.black : Colors.white) : p.text;
    return Tappable(
      onTap: onTap,
      semanticLabel: tooltip,
      scale: 0.9,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg,
          boxShadow: filled || p.isDark ? null : const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 2))],
          border: p.isDark && !filled ? Border.all(color: const Color(0x14FFFFFF), width: 0.5) : null,
        ),
        child: Icon(icon, size: size * 0.46, color: fg),
      ),
    );
  }
}

/// Spring-scale tap target with sound + haptic. Exposes [semanticLabel]
/// as a single accessible button.
class Tappable extends ConsumerStatefulWidget {
  const Tappable({super.key, required this.child, this.onTap, this.onLongPress, this.sfx = Sfx.tap, this.scale = 0.96, this.semanticLabel, this.dim = false});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Sfx? sfx;
  final double scale;
  final String? semanticLabel;

  /// Dim instead of scale (list rows).
  final bool dim;

  @override
  ConsumerState<Tappable> createState() => _TappableState();
}

class _TappableState extends ConsumerState<Tappable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    Widget child = widget.dim
        ? AnimatedOpacity(
            opacity: _down ? 0.55 : 1,
            duration: Duration(milliseconds: _down ? 60 : 220),
            child: widget.child,
          )
        : AnimatedScale(
            scale: _down ? widget.scale : 1,
            duration: Duration(milliseconds: _down ? 90 : 380),
            curve: _down ? Curves.easeOut : Curves.elasticOut,
            child: widget.child,
          );
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      enabled: enabled,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onLongPress: widget.onLongPress,
        onTap: enabled
            ? () {
                if (widget.sfx != null) ref.read(feedbackProvider).play(widget.sfx!);
                widget.onTap!();
              }
            : null,
        child: child,
      ),
    );
  }
}

/// Bold section title with an optional "See All" action.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction, this.top = 26});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final double top;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(title, style: T.title3(p.text).copyWith(fontWeight: FontWeight.w700)),
          ),
          if (action != null)
            Tappable(
              onTap: onAction,
              dim: true,
              semanticLabel: action,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(action!, style: T.subhead(p.muted)),
                    const SizedBox(width: 2),
                    Icon(CupertinoIcons.chevron_right, size: 13, color: p.faint),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small grey caps header used above an inset group (iOS Settings style).
class GroupHeader extends StatelessWidget {
  const GroupHeader(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(36, 22, 36, 7),
    child: Text(text.toUpperCase(), style: T.footnote(context.pal.muted).copyWith(letterSpacing: 0.1)),
  );
}

/// iOS inset-grouped card. Rows are separated by hairlines inset to
/// [dividerIndent].
class InsetGroup extends StatelessWidget {
  const InsetGroup({
    super.key,
    required this.children,
    this.footer,
    this.dividerIndent = 16,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    this.radius = 22,
  });
  final List<Widget> children;
  final String? footer;
  final double dividerIndent;
  final EdgeInsets margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: ColoredBox(
              color: p.card,
              child: Column(
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    children[i],
                    if (i != children.length - 1)
                      Padding(
                        padding: EdgeInsets.only(left: dividerIndent),
                        child: Container(height: 0.5, color: p.separator),
                      ),
                  ],
                ],
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 7, 20, 0),
              child: Text(footer!, style: T.footnote(p.muted)),
            ),
        ],
      ),
    );
  }
}

/// A row inside an [InsetGroup]: leading, title/subtitle, value, chevron.
class GroupRow extends StatefulWidget {
  const GroupRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.chevron,
    this.destructive = false,
    this.minHeight = 52,
    this.titleStyle,
    this.titleLines = 1,
  });

  final int titleLines;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool? chevron;
  final bool destructive;
  final double minHeight;
  final TextStyle? titleStyle;

  @override
  State<GroupRow> createState() => _GroupRowState();
}

class _GroupRowState extends State<GroupRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final showChevron = widget.chevron ?? (widget.onTap != null && widget.trailing == null);
    return Semantics(
      button: widget.onTap != null,
      // Tappable rows read as one label; rows with a switch keep their children.
      label: widget.onTap != null ? [widget.title, widget.subtitle, widget.value].whereType<String>().join(', ') : null,
      excludeSemantics: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
        onTapCancel: widget.onTap == null ? null : () => setState(() => _down = false),
        onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedContainer(
          duration: Duration(milliseconds: _down ? 0 : 280),
          color: _down ? p.fill : Colors.transparent,
          constraints: BoxConstraints(minHeight: widget.minHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      maxLines: widget.titleLines,
                      overflow: TextOverflow.ellipsis,
                      style: widget.titleStyle ?? T.body(widget.destructive ? p.red : p.text),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(widget.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.footnote(p.muted)),
                    ],
                  ],
                ),
              ),
              if (widget.value != null) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: Text(widget.value!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: T.body(p.muted)),
                ),
              ],
              if (widget.trailing != null) ...[const SizedBox(width: 10), widget.trailing!],
              if (showChevron) ...[const SizedBox(width: 8), Icon(CupertinoIcons.chevron_right, size: 15, color: p.faint)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Coloured rounded-square icon (Settings app style).
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, required this.color, this.size = 30});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(size * 0.26),
      gradient: LinearGradient(colors: [Color.lerp(color, Colors.white, 0.12)!, color], begin: Alignment.topCenter, end: Alignment.bottomCenter),
    ),
    child: Icon(icon, color: Colors.white, size: size * 0.6),
  );
}

/// Neutral circular icon used as a list-row leading for entries.
class RowIcon extends StatelessWidget {
  const RowIcon(this.icon, {super.key, this.size = 42, this.tint});
  final IconData icon;
  final double size;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (tint ?? p.text).withValues(alpha: tint == null ? (p.isDark ? 0.12 : 0.06) : 0.15),
      ),
      child: Icon(icon, size: size * 0.45, color: tint ?? p.text),
    );
  }
}

enum ButtonKind { filled, tinted, plain, destructive }

/// iOS capsule button.
class AppleButton extends StatelessWidget {
  const AppleButton({
    super.key,
    required this.label,
    this.onTap,
    this.kind = ButtonKind.filled,
    this.icon,
    this.loading = false,
    this.height = 54,
    this.expand = true,
  });
  final String label;
  final VoidCallback? onTap;
  final ButtonKind kind;
  final IconData? icon;
  final bool loading;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (bg, fg) = switch (kind) {
      ButtonKind.filled => (p.text, p.isDark ? Colors.black : Colors.white),
      ButtonKind.tinted => (p.fill, p.text),
      ButtonKind.plain => (Colors.transparent, p.text),
      ButtonKind.destructive => (p.red.withValues(alpha: 0.14), p.red),
    };
    final disabled = onTap == null && !loading;
    return Tappable(
      onTap: loading ? null : onTap,
      semanticLabel: label,
      scale: 0.97,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: disabled ? 0.35 : 1,
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: expand ? 0 : 20),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(height / 2)),
          alignment: Alignment.center,
          child: loading
              ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
                    Text(label, style: T.headline(fg)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// iOS segmented control with a sliding raised thumb.
class AppleSegmented extends StatelessWidget {
  const AppleSegmented({super.key, required this.labels, required this.index, required this.onChanged, this.icons, this.height = 36});
  final List<String> labels;
  final List<IconData>? icons;
  final int index;
  final ValueChanged<int> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final n = labels.length;
    return Container(
      height: height,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(color: p.fill, borderRadius: BorderRadius.circular(height / 2)),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(n == 1 ? 0 : -1 + 2 * index / (n - 1), 0),
            duration: const Duration(milliseconds: 420),
            curve: const ElasticOutCurve(0.95),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: p.isDark ? const Color(0xFF636366) : Colors.white,
                  borderRadius: BorderRadius.circular(height / 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 3)),
                    BoxShadow(color: Color(0x0A000000), blurRadius: 1, offset: Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Tappable(
                    scale: 0.94,
                    sfx: Sfx.key,
                    semanticLabel: labels[i],
                    onTap: () => onChanged(i),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icons != null) ...[Icon(icons![i], size: 15, color: p.text), const SizedBox(width: 5)],
                          Text(labels[i], style: T.subhead(p.text).copyWith(fontWeight: i == index ? FontWeight.w600 : FontWeight.w500)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Floating Liquid-Glass-style tab bar.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({super.key, required this.index, required this.onChanged, required this.icons, required this.activeIcons, required this.labels});
  final int index;
  final ValueChanged<int> onChanged;
  final List<IconData> icons;
  final List<IconData> activeIcons;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const itemW = 78.0;
    final n = icons.length;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.5 : 0.12),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Glass(
        radius: BorderRadius.circular(34),
        border: true,
        child: SizedBox(
          height: 64,
          width: itemW * n + 8,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 480),
                curve: const ElasticOutCurve(0.9),
                left: 4 + index * itemW,
                top: 4,
                bottom: 4,
                width: itemW,
                child: Container(
                  decoration: BoxDecoration(color: p.fill, borderRadius: BorderRadius.circular(30)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    for (var i = 0; i < n; i++)
                      SizedBox(
                        width: itemW,
                        child: Tappable(
                          semanticLabel: labels[i],
                          scale: 0.88,
                          onTap: () => onChanged(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Icon(
                                  i == index ? activeIcons[i] : icons[i],
                                  key: ValueKey('$i${i == index}'),
                                  size: 23,
                                  color: i == index ? p.text : p.muted,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                labels[i],
                                style: T.caption2(i == index ? p.text : p.muted).copyWith(fontWeight: i == index ? FontWeight.w600 : FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// iOS switch in the system green.
class AppleSwitch extends StatelessWidget {
  const AppleSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(
    value: value,
    onChanged: onChanged == null
        ? null
        : (v) {
            HapticFeedback.lightImpact();
            onChanged!(v);
          },
    activeTrackColor: context.pal.green,
  );
}

/// iOS alert. Returns true when the confirm action is chosen.
Future<bool> appleConfirm(BuildContext context, {required String title, String? message, String confirm = 'Continue', bool destructive = false}) async {
  final r = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (d) => Theme(
      data: Theme.of(context),
      child: CupertinoAlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          CupertinoDialogAction(isDefaultAction: !destructive, isDestructiveAction: destructive, onPressed: () => Navigator.pop(d, true), child: Text(confirm)),
        ],
      ),
    ),
  );
  return r ?? false;
}

/// Floating capsule toast.
void toast(BuildContext context, String message) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Text(message, textAlign: TextAlign.center),
      duration: const Duration(milliseconds: 2200),
    ),
  );
}

/// Title row for bottom sheets: Cancel · Title · Done.
class SheetBar extends StatelessWidget {
  const SheetBar({super.key, required this.title, this.leading, this.trailing});
  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Align(alignment: Alignment.centerLeft, child: leading ?? const SizedBox()),
          ),
          Expanded(
            child: Text(title, textAlign: TextAlign.center, style: T.headline(p.text)),
          ),
          SizedBox(
            width: 90,
            child: Align(alignment: Alignment.centerRight, child: trailing ?? const SizedBox()),
          ),
        ],
      ),
    );
  }
}

/// Text action for sheet bars ("Cancel", "Done").
class TextAction extends StatelessWidget {
  const TextAction(this.label, {super.key, required this.onTap, this.bold = false, this.color});
  final String label;
  final VoidCallback? onTap;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tappable(
      onTap: onTap,
      dim: true,
      semanticLabel: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text(label, style: (bold ? T.headline : T.body)(onTap == null ? p.faint : (color ?? p.text))),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../ui/widgets/basics.dart';

/// Kharcha Kro mark: a coin with a "K" cut-out, drawn in code (original).
class KkLogo extends StatelessWidget {
  const KkLogo({super.key, this.size = 72});
  final double size;

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox(width: size, height: size, child: CustomPaint(painter: _LogoPainter())),
      );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s / 2, s / 2);
    canvas.drawCircle(c, s / 2, Paint()..color = Colors.white);
    canvas.drawCircle(c, s * 0.42, Paint()..color = const Color(0xFF111111)..style = PaintingStyle.stroke..strokeWidth = s * 0.025);
    final k = Paint()
      ..color = const Color(0xFF111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(Offset(s * 0.38, s * 0.3), Offset(s * 0.38, s * 0.7), k);
    final path = Path()
      ..moveTo(s * 0.64, s * 0.3)
      ..lineTo(s * 0.42, s * 0.5)
      ..lineTo(s * 0.65, s * 0.7);
    canvas.drawPath(path, k);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Black auth scaffold with back button and staggered children.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.subtitle, required this.children, this.showBack = true});
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      const KkLogo(size: 54),
      const SizedBox(height: 26),
      Text(title, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1, height: 1.1)),
      const SizedBox(height: 8),
      Text(subtitle, style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 15, height: 1.4)),
      const SizedBox(height: 30),
      ...children,
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
            children: [for (var i = 0; i < items.length; i++) FadeSlideIn(index: i, child: items[i])],
          ),
          if (showBack && Navigator.of(context).canPop())
            Positioned(
              left: 16,
              top: 8,
              child: CircleIconButton(icon: Icons.chevron_left_rounded, onDark: true, tooltip: 'Back', onTap: () => Navigator.of(context).pop()),
            ),
        ]),
      ),
    );
  }
}

/// White pill on black.
class WhitePill extends StatelessWidget {
  const WhitePill({super.key, required this.label, required this.onTap, this.loading = false});
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: loading ? null : onTap,
        semanticLabel: label,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(colors: [Color(0xFFF4F3F1), Color(0xFFC9C7C4)]),
          ),
          child: loading
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.black))
              : Text(label, style: const TextStyle(color: Color(0xFF111111), fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
}

class AuthField extends StatefulWidget {
  const AuthField({super.key, required this.controller, required this.hint, this.icon, this.obscure = false, this.keyboard, this.validator, this.action, this.onSubmit, this.fieldKey, this.caps = TextCapitalization.none});
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboard;
  final String? Function(String)? validator;
  final TextInputAction? action;
  final VoidCallback? onSubmit;
  final Key? fieldKey;
  final TextCapitalization caps;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          key: widget.fieldKey,
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboard,
          textInputAction: widget.action,
          textCapitalization: widget.caps,
          autocorrect: false,
          onFieldSubmitted: (_) => widget.onSubmit?.call(),
          validator: widget.validator == null ? null : (v) => widget.validator!(v ?? ''),
          style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: widget.hint,
            fillColor: const Color(0xFF121214),
            prefixIcon: widget.icon == null ? null : Icon(widget.icon, color: const Color(0xFF8E8E93), size: 20),
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: const Color(0xFF8E8E93), size: 20),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFF242427))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Colors.white, width: 1.3)),
          ),
        ),
      );
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 220),
        child: message == null
            ? const SizedBox(width: double.infinity)
            : Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0x22FF6B6B), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x55FF6B6B))),
                child: Text(message!, style: const TextStyle(color: Color(0xFFFF9A9A), fontWeight: FontWeight.w600)),
              ),
      );
}

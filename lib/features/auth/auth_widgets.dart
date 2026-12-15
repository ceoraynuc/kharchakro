import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../ui/theme.dart';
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
    child: SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LogoPainter()),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s / 2, s / 2);
    canvas.drawCircle(c, s / 2, Paint()..color = Colors.white);
    canvas.drawCircle(
      c,
      s * 0.42,
      Paint()
        ..color = const Color(0xFF111111)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025,
    );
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

/// App icon tile (rounded square with the coin), like an App Store icon.
class AppIconTile extends StatelessWidget {
  const AppIconTile({super.key, this.size = 76});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.225),
      gradient: const LinearGradient(colors: [Color(0xFF2C2C2E), Color(0xFF0A0A0A)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
      border: Border.all(color: const Color(0x26FFFFFF), width: 0.6),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 10))],
    ),
    child: Center(child: KkLogo(size: size * 0.66)),
  );
}

/// Black auth page: centred icon, title, subtitle, then [children].
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.subtitle, required this.children, this.showBack = true});
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      const Center(child: AppIconTile()),
      const SizedBox(height: 26),
      Text(title, textAlign: TextAlign.center, style: T.title1(Colors.white).copyWith(fontSize: 30)),
      const SizedBox(height: 8),
      Text(subtitle, textAlign: TextAlign.center, style: T.body(const Color(0x99EBEBF5))),
      const SizedBox(height: 30),
      ...children,
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
              children: [for (var i = 0; i < items.length; i++) FadeSlideIn(index: i, child: items[i])],
            ),
            if (showBack && Navigator.of(context).canPop()) const Positioned(left: 12, top: 6, child: BackPill(dark: true)),
          ],
        ),
      ),
    );
  }
}

/// White capsule on black.
class WhitePill extends StatelessWidget {
  const WhitePill({super.key, required this.label, required this.onTap, this.loading = false});
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: loading ? null : onTap,
    semanticLabel: label,
    scale: 0.97,
    child: Container(
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(27), color: Colors.white),
      child: loading
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.black))
          : Text(label, style: T.headline(Colors.black)),
    ),
  );
}

/// Fields stacked in one rounded card with hairlines (Apple Account style).
class AuthFieldGroup extends StatelessWidget {
  const AuthFieldGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: ColoredBox(
      color: const Color(0xFF1C1C1E),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Container(height: 0.5, color: const Color(0x5C545458)),
              ),
          ],
        ],
      ),
    ),
  );
}

class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.keyboard,
    this.action,
    this.onSubmit,
    this.fieldKey,
    this.caps = TextCapitalization.none,
    this.autofill,
  });
  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final VoidCallback? onSubmit;
  final Key? fieldKey;
  final TextCapitalization caps;
  final Iterable<String>? autofill;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) => TextField(
    key: widget.fieldKey,
    controller: widget.controller,
    obscureText: _hidden,
    keyboardType: widget.keyboard,
    textInputAction: widget.action,
    textCapitalization: widget.caps,
    autofillHints: widget.autofill,
    autocorrect: false,
    onSubmitted: (_) => widget.onSubmit?.call(),
    style: T.body(Colors.white),
    decoration: InputDecoration(
      hintText: widget.hint,
      hintStyle: T.body(const Color(0x4DEBEBF5)),
      filled: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      suffixIcon: widget.obscure
          ? IconButton(
              tooltip: _hidden ? 'Show password' : 'Hide password',
              icon: Icon(_hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash, color: const Color(0x99EBEBF5), size: 20),
              onPressed: () => setState(() => _hidden = !_hidden),
            )
          : null,
    ),
  );
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 240),
    curve: Curves.easeOutCubic,
    child: message == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                const Icon(CupertinoIcons.exclamationmark_circle_fill, color: Color(0xFFFF453A), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(message!, style: T.subhead(const Color(0xFFFF453A)).copyWith(fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
  );
}

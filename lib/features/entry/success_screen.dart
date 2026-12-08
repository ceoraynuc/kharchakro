import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';

/// Check mark pops in, amount, details card, Done.
class SuccessScreen extends StatefulWidget {
  const SuccessScreen({super.key, required this.entry, this.personName, this.extraNote});
  final Entry entry;
  final String? personName;
  final String? extraNote;

  @override
  State<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends State<SuccessScreen> with TickerProviderStateMixin {
  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final _rest = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 280), () {
      if (mounted) _rest.forward();
    });
  }

  @override
  void dispose() {
    _pop.dispose();
    _rest.dispose();
    super.dispose();
  }

  String get _headline {
    final who = widget.personName ?? '';
    return switch (widget.entry.kind) {
      EntryKind.expense => 'Expense saved',
      EntryKind.income => 'Income added',
      EntryKind.lent => 'Lent to $who',
      EntryKind.borrowed => 'Borrowed from $who',
      EntryKind.repaidToMe => 'Received from $who',
      EntryKind.repaidByMe => 'Paid back to $who',
    };
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final ref = 'KK-${e.id.replaceAll('-', '').substring(0, 6).toUpperCase()}';
    final rows = <(String, String)>[
      if (widget.personName != null) (e.kind.isIncoming ? 'From' : 'To', widget.personName!),
      ('For', e.category),
      ('How', e.method.label),
      ('When', DateFormat('d MMM, h:mm a').format(e.date)),
      if (e.place != null) ('Where', e.place!),
      if (e.dueDate != null) ('Due', DateFormat('d MMM yyyy').format(e.dueDate!)),
      if (e.recurrence != Recurrence.none) ('Repeats', e.recurrence.label),
      ('Reference', ref),
    ];
    return Theme(
      data: blackTheme(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(center: Alignment(0, -0.55), radius: 0.9, colors: [Color(0xFF1C1C1E), Colors.black]),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(children: [
                const SizedBox(height: 48),
                ScaleTransition(
                  scale: CurvedAnimation(parent: _pop, curve: Curves.elasticOut),
                  child: Container(
                    key: const ValueKey('success-check'),
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [Color(0xFFE6E3DF), Color(0xFF9E9B97)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      boxShadow: [BoxShadow(color: Color(0x33FFFFFF), blurRadius: 40)],
                    ),
                    child: AnimatedBuilder(
                      animation: _pop,
                      builder: (_, _) => CustomPaint(painter: _CheckPainter(Curves.easeOut.transform(((_pop.value - 0.15) / 0.5).clamp(0.0, 1.0)))),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                FadeTransition(
                  opacity: _rest,
                  child: Column(children: [
                    Text(Money.format(e.amountMinor, e.currency, forceDecimals: true),
                        style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: -1)),
                    const SizedBox(height: 6),
                    Text(_headline, style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 15)),
                    if (widget.extraNote != null) ...[
                      const SizedBox(height: 6),
                      Text(widget.extraNote!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6E6E73), fontSize: 13)),
                    ],
                  ]),
                ),
                const SizedBox(height: 26),
                Expanded(
                  child: SingleChildScrollView(
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0xFF141416), borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(children: [
                        for (var i = 0; i < rows.length; i++)
                          FadeSlideIn(
                            index: i + 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              decoration: BoxDecoration(border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFF232326)))),
                              child: Row(children: [
                                Text(rows[i].$1, style: const TextStyle(color: Color(0xFF6E6E73), fontSize: 14)),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(rows[i].$2,
                                      textAlign: TextAlign.right,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                                ),
                              ]),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Pressable(
                  semanticLabel: 'Done',
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(colors: [Color(0xFFE4E2DF), Color(0xFFA9A7A4)]),
                    ),
                    child: const Text('Done', style: TextStyle(color: Color(0xFF111111), fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 12),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.32, w * 0.52)
      ..lineTo(w * 0.45, w * 0.64)
      ..lineTo(w * 0.69, w * 0.38);
    final metric = path.computeMetrics().first;
    final paint = Paint()
      ..color = const Color(0xFF111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t;
}

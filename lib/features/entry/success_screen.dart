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
            gradient: RadialGradient(center: Alignment(0, -0.6), radius: 0.85, colors: [Color(0xFF26262A), Colors.black]),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  const SizedBox(height: 48),
                  ScaleTransition(
                    scale: CurvedAnimation(parent: _pop, curve: Curves.elasticOut),
                    child: Container(
                      key: const ValueKey('success-check'),
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [BoxShadow(color: Color(0x40FFFFFF), blurRadius: 50, spreadRadius: 2)],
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
                    child: Column(
                      children: [
                        Text(Money.format(e.amountMinor, e.currency, forceDecimals: true), style: T.money(Colors.white, 42, weight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(_headline, style: T.body(const Color(0x99EBEBF5))),
                        if (widget.extraNote != null) ...[
                          const SizedBox(height: 6),
                          Text(widget.extraNote!, textAlign: TextAlign.center, style: T.footnote(const Color(0x99EBEBF5))),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Container(
                        decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(22)),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            for (var i = 0; i < rows.length; i++)
                              FadeSlideIn(
                                index: i + 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                  decoration: BoxDecoration(
                                    border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0x5C545458), width: 0.5)),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(rows[i].$1, style: T.body(const Color(0x99EBEBF5))),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Text(
                                          rows[i].$2,
                                          textAlign: TextAlign.right,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: T.body(Colors.white),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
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
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), color: Colors.white),
                      child: Text('Done', style: T.headline(Colors.black)),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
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

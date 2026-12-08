import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/rolling_number.dart';
import 'auth_widgets.dart';

/// Three animated intro pages, shown once before the first login.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  final _page = PageController();
  int _i = 0;
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  static const _pages = [
    ('Every rupee,\naccounted for.', 'Log spending in two taps with a keypad made for speed.'),
    ('Udhaar, without\nthe awkwardness.', 'Track who owes you and who you owe. Settle up with a slide.'),
    ('Reminders that\nactually remind.', 'Due dates, overdue nudges, and a little roast if you disappear.'),
  ];

  @override
  void dispose() {
    _page.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
            child: Row(children: [
              const KkLogo(size: 34),
              const SizedBox(width: 10),
              const Text('Kharcha Kro', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
              const Spacer(),
              TextButton(onPressed: widget.onDone, child: const Text('Skip', style: TextStyle(color: Color(0xFF8E8E93)))),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _i = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Center(child: AnimatedBuilder(animation: _loop, builder: (_, _) => _Illustration(page: i, t: _loop.value)))),
                  FadeSlideIn(
                    key: ValueKey('t$i'),
                    child: Text(_pages[i].$1, style: const TextStyle(color: Colors.white, fontSize: 34, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -1)),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    key: ValueKey('s$i'),
                    index: 2,
                    child: Text(_pages[i].$2, style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 15.5, height: 1.45)),
                  ),
                  const SizedBox(height: 26),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Row(children: [
              for (var i = 0; i < _pages.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.only(right: 6),
                  width: i == _i ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: i == _i ? Colors.white : const Color(0xFF3A3A3E), borderRadius: BorderRadius.circular(4)),
                ),
              const Spacer(),
              SizedBox(
                width: 150,
                child: WhitePill(
                  label: _i == _pages.length - 1 ? 'Get started' : 'Next',
                  onTap: () => _i == _pages.length - 1
                      ? widget.onDone()
                      : _page.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.page, required this.t});
  final int page;
  final double t;

  @override
  Widget build(BuildContext context) {
    switch (page) {
      case 0:
        final values = [12450, 12570, 13020, 12890];
        final v = values[(t * 4).floor() % 4];
        return Container(
          width: 270,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: const Color(0xFF141416), borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0xFF26262A))),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Spent this month', style: TextStyle(color: Color(0xFF8E8E93))),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RollingNumber('Rs ${v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}',
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 16),
            for (final (icon, label, amt) in [(Icons.coffee_rounded, 'Chai', '120'), (Icons.local_gas_station_rounded, 'Fuel', '4,200'), (Icons.restaurant_rounded, 'Food', '1,450')])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Icon(icon, color: Colors.white70, size: 18),
                  const SizedBox(width: 10),
                  Text(label, style: const TextStyle(color: Colors.white)),
                  const Spacer(),
                  Text('Rs $amt', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ]),
              ),
          ]),
        );
      case 1:
        final x = math.sin(t * 2 * math.pi);
        return SizedBox(
          width: 290,
          height: 200,
          child: Stack(alignment: Alignment.center, children: [
            const Positioned(left: 10, child: Avatar(name: 'You', size: 86)),
            const Positioned(right: 10, child: Avatar(name: 'Ali Raza', size: 86)),
            Transform.translate(
              offset: Offset(70 * x, -24 * (1 - x.abs())),
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFF0EEEA), Color(0xFFA9A6A2)])),
                child: const Center(child: Text('Rs', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800))),
              ),
            ),
            Positioned(
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFF141416), borderRadius: BorderRadius.circular(20)),
                child: const Text('Ali owes you Rs 5,000', style: TextStyle(color: Color(0xFF7FE0B5), fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        );
      default:
        final swing = math.sin(t * 2 * math.pi * 2) * 0.25 * (t < 0.5 ? 1 : 0);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Transform.rotate(angle: swing, alignment: Alignment.topCenter, child: const Icon(Icons.notifications_rounded, color: Colors.white, size: 92)),
          const SizedBox(height: 18),
          Opacity(
            opacity: (t * 3).clamp(0.0, 1.0),
            child: Container(
              width: 280,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF1C1C1F), borderRadius: BorderRadius.circular(20)),
              child: const Row(children: [
                KkLogo(size: 34),
                SizedBox(width: 10),
                Expanded(child: Text("I think you're getting poorer day by day 👀", style: TextStyle(color: Colors.white, fontSize: 13.5))),
              ]),
            ),
          ),
        ]);
    }
  }
}

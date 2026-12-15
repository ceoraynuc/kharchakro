import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/app_lock.dart';
import '../../services/feedback.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/controls.dart';

/// Four dots that fill as digits are typed; shake on error.
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.count, this.error = false});
  final int count;
  final bool error;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(error),
    tween: Tween(begin: error ? 1 : 0, end: 0),
    duration: const Duration(milliseconds: 420),
    builder: (_, v, child) => Transform.translate(offset: Offset(12 * v * (v * 10 % 2 < 1 ? 1 : -1), 0), child: child),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 4; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            margin: const EdgeInsets.symmetric(horizontal: 10),
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < count ? (error ? const Color(0xFFFF453A) : Colors.white) : Colors.transparent,
              border: Border.all(color: error ? const Color(0xFFFF453A) : Colors.white, width: 1.3),
            ),
          ),
      ],
    ),
  );
}

/// Choose + confirm a 4-digit PIN. Pops `true` when saved.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String _first = '';
  String _pin = '';
  bool _error = false;

  Future<void> _key(String k) async {
    if (k == '.') return;
    setState(() {
      _error = false;
      _pin = k == 'back' ? (_pin.isEmpty ? '' : _pin.substring(0, _pin.length - 1)) : (_pin.length < 4 ? _pin + k : _pin);
    });
    if (_pin.length < 4) return;
    await Future.delayed(const Duration(milliseconds: 150));
    if (_first.isEmpty) {
      setState(() {
        _first = _pin;
        _pin = '';
      });
    } else if (_first == _pin) {
      await ref.read(appLockProvider).setPin(_pin);
      ref.read(feedbackProvider).play(Sfx.success);
      if (mounted) Navigator.of(context).pop(true);
    } else {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() {
        _error = true;
        _first = '';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: blackTheme(),
    child: Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CircleIconButton(icon: CupertinoIcons.xmark, onDark: true, tooltip: 'Cancel', onTap: () => Navigator.of(context).pop(false)),
              ),
            ),
            const Spacer(),
            const Icon(CupertinoIcons.lock_fill, color: Colors.white, size: 32),
            const SizedBox(height: 16),
            Text(_error ? 'Passcodes didn\'t match' : (_first.isEmpty ? 'Choose a Passcode' : 'Confirm Passcode'), style: T.title3(Colors.white)),
            const SizedBox(height: 4),
            Text(_error ? 'Try again.' : 'Four digits to unlock Kharcha Kro.', style: T.subhead(const Color(0x99EBEBF5))),
            const SizedBox(height: 26),
            PinDots(count: _pin.length, error: _error),
            const Spacer(),
            SizedBox(
              height: 380,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 44),
                child: Keypad(onKey: _key, showDot: false, circles: true),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    ),
  );
}

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../services/app_lock.dart';
import '../../services/feedback.dart';
import '../../services/settings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/controls.dart';
import '../settings/pin_setup_screen.dart';
import 'auth_widgets.dart';

/// Covers the app until the PIN (or fingerprint / face) is entered.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _pin = '';
  bool _error = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(settingsProvider).biometrics) WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
  }

  Future<void> _bio() async {
    if (await ref.read(appLockProvider).authenticateBiometric()) ref.read(lockedProvider.notifier).unlock();
  }

  Future<void> _key(String k) async {
    if (k == '.') return;
    setState(() {
      _error = false;
      _pin = k == 'back' ? (_pin.isEmpty ? '' : _pin.substring(0, _pin.length - 1)) : (_pin.length < 4 ? _pin + k : _pin);
    });
    if (_pin.length < 4) return;
    if (await ref.read(appLockProvider).checkPin(_pin)) {
      ref.read(feedbackProvider).play(Sfx.success);
      ref.read(lockedProvider.notifier).unlock();
    } else {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() {
        _error = true;
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bio = ref.watch(settingsProvider).biometrics;
    return Theme(
      data: blackTheme(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(children: [
            const Spacer(),
            const KkLogo(size: 60),
            const SizedBox(height: 20),
            Text(_error ? 'Wrong PIN, try again' : 'Enter your PIN', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
            const SizedBox(height: 26),
            PinDots(count: _pin.length, error: _error),
            const Spacer(),
            SizedBox(height: 300, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 30), child: Keypad(onKey: _key, showDot: false))),
            if (bio)
              TextButton.icon(
                onPressed: _bio,
                icon: const Icon(Icons.fingerprint_rounded, color: Colors.white),
                label: const Text('Use biometrics', style: TextStyle(color: Colors.white)),
              ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
  }
}

/// Shown once after a local sign-up: the only way to reset the password.
class RecoveryCodeScreen extends ConsumerWidget {
  const RecoveryCodeScreen({super.key, required this.code});
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Theme(
        data: blackTheme(),
        child: AuthScaffold(
          title: 'Save your\nrecovery code',
          subtitle: 'Your account lives only on this phone, so there\'s no reset email. If you forget your password, this code is the way back in.',
          showBack: false,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 26),
              decoration: BoxDecoration(color: const Color(0xFF141416), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF2A2A2E))),
              child: Center(
                child: SelectableText(code, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 2.5)),
              ),
            ),
            const SizedBox(height: 14),
            Pressable(
              onTap: () {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied')));
              },
              child: const Center(child: Text('Copy code', style: TextStyle(color: Color(0xFFBDBDC2), fontWeight: FontWeight.w700))),
            ),
            const SizedBox(height: 28),
            WhitePill(label: 'I saved it', onTap: () => ref.read(pendingRecoveryCodeProvider.notifier).set(null)),
          ],
        ),
      );
}

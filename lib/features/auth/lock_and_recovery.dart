import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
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
          child: Column(
            children: [
              const Spacer(),
              const AppIconTile(size: 64),
              const SizedBox(height: 22),
              Text(_error ? 'Wrong PIN, try again' : 'Enter Passcode', style: T.title3(Colors.white)),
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
              if (bio) TextAction('Use Face ID / Fingerprint', color: Colors.white, onTap: _bio),
              const SizedBox(height: 16),
            ],
          ),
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
          decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              const Icon(CupertinoIcons.lock_shield_fill, color: Color(0x99EBEBF5), size: 26),
              const SizedBox(height: 10),
              SelectableText(code, style: T.money(Colors.white, 26, weight: FontWeight.w700).copyWith(letterSpacing: 2.5)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Pressable(
          onTap: () {
            Clipboard.setData(ClipboardData(text: code));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied')));
          },
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.doc_on_doc, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text('Copy Code', style: T.subhead(Colors.white).copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        WhitePill(label: 'I saved it', onTap: () => ref.read(pendingRecoveryCodeProvider.notifier).set(null)),
      ],
    ),
  );
}

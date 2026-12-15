import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/auth/auth_repository.dart';
import '../../services/feedback.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import 'auth_widgets.dart';

/// Small helper: runs [validators] in order and returns the first error.
String? _firstError(List<String? Function()> validators) {
  for (final v in validators) {
    final e = v();
    if (e != null) return e;
  }
  return null;
}

class _LinkText extends StatelessWidget {
  const _LinkText(this.lead, this.link, {required this.onTap});
  final String lead;
  final String link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
    child: Tappable(
      onTap: onTap,
      dim: true,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: lead, style: T.subhead(const Color(0x99EBEBF5))),
              TextSpan(
                text: link,
                style: T.subhead(Colors.white).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = _firstError([() => validateEmail(_email.text), () => _pass.text.isEmpty ? 'Enter your password' : null]);
    if (err != null) {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).signIn(_email.text, _pass.text);
      ref.read(feedbackProvider).play(Sfx.success);
    } on AuthException catch (e) {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: blackTheme(),
    child: AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Sign in to see who owes you\nand where your money went.',
      showBack: false,
      children: [
        ErrorBanner(_error),
        AuthFieldGroup(
          children: [
            AuthField(
              fieldKey: const ValueKey('login-email'),
              controller: _email,
              hint: 'Email',
              keyboard: TextInputType.emailAddress,
              action: TextInputAction.next,
              autofill: const [AutofillHints.email],
            ),
            AuthField(
              fieldKey: const ValueKey('login-password'),
              controller: _pass,
              hint: 'Password',
              obscure: true,
              action: TextInputAction.done,
              onSubmit: _submit,
              autofill: const [AutofillHints.password],
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Tappable(
            onTap: () => Navigator.of(context).push(PushRoute(const ForgotPasswordScreen())),
            dim: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Text('Forgot password?', style: T.subhead(const Color(0x99EBEBF5))),
            ),
          ),
        ),
        const SizedBox(height: 14),
        WhitePill(label: 'Log in', loading: _busy, onTap: _submit),
        const SizedBox(height: 18),
        _LinkText('New here? ', 'Create an account', onTap: () => Navigator.of(context).push(PushRoute(const SignUpScreen()))),
      ],
    ),
  );
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = _firstError([
      () => _name.text.trim().isEmpty ? 'Tell us your name' : null,
      () => validateEmail(_email.text),
      () => validatePassword(_pass.text),
    ]);
    if (err != null) {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final code = await ref.read(authProvider.notifier).signUp(_name.text, _email.text, _pass.text);
      ref.read(pendingRecoveryCodeProvider.notifier).set(code);
      ref.read(feedbackProvider).play(Sfx.success);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on AuthException catch (e) {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final local = ref.read(authRepositoryProvider).resetMode == PasswordResetMode.recoveryCode;
    return Theme(
      data: blackTheme(),
      child: AuthScaffold(
        title: 'Create account',
        subtitle: local ? 'Your account lives on this phone.\nNo internet needed.' : 'Sign up with your email.',
        children: [
          ErrorBanner(_error),
          AuthFieldGroup(
            children: [
              AuthField(
                fieldKey: const ValueKey('signup-name'),
                controller: _name,
                hint: 'Your name',
                action: TextInputAction.next,
                caps: TextCapitalization.words,
                autofill: const [AutofillHints.name],
              ),
              AuthField(
                fieldKey: const ValueKey('signup-email'),
                controller: _email,
                hint: 'Email',
                keyboard: TextInputType.emailAddress,
                action: TextInputAction.next,
                autofill: const [AutofillHints.email],
              ),
              AuthField(
                fieldKey: const ValueKey('signup-password'),
                controller: _pass,
                hint: 'Password (6+ characters)',
                obscure: true,
                action: TextInputAction.done,
                onSubmit: _submit,
                autofill: const [AutofillHints.newPassword],
              ),
            ],
          ),
          const SizedBox(height: 22),
          WhitePill(label: 'Create account', loading: _busy, onTap: _submit),
          const SizedBox(height: 16),
          Text(
            'Passwords are salted and hashed. Your entries never leave this phone unless you export them.',
            textAlign: TextAlign.center,
            style: T.footnote(const Color(0x66EBEBF5)),
          ),
        ],
      ),
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _done = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _pass.dispose();
    super.dispose();
  }

  bool get _local => ref.read(authRepositoryProvider).resetMode == PasswordResetMode.recoveryCode;

  Future<void> _submit() async {
    final err = _firstError([
      () => validateEmail(_email.text),
      if (_local) () => _code.text.trim().isEmpty ? 'Enter your recovery code' : null,
      if (_local) () => validatePassword(_pass.text),
    ]);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(email: _email.text, recoveryCode: _code.text, newPassword: _pass.text);
      ref.read(feedbackProvider).play(Sfx.success);
      setState(() => _done = true);
    } on AuthException catch (e) {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final local = _local;
    return Theme(
      data: blackTheme(),
      child: AuthScaffold(
        title: 'Reset password',
        subtitle: local ? 'Use the recovery code you saved\nwhen you created your account.' : 'We\'ll email you a link to reset it.',
        children: [
          ErrorBanner(_error),
          if (_done)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                local ? 'Password changed. You can log in now.' : 'Check your inbox for the reset link.',
                textAlign: TextAlign.center,
                style: T.subhead(const Color(0xFF30D158)).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          AuthFieldGroup(
            children: [
              AuthField(controller: _email, hint: 'Email', keyboard: TextInputType.emailAddress),
              if (local) ...[
                AuthField(controller: _code, hint: 'Recovery code (XXXX-XXXX-XXXX)', caps: TextCapitalization.characters),
                AuthField(controller: _pass, hint: 'New password', obscure: true),
              ],
            ],
          ),
          const SizedBox(height: 22),
          WhitePill(
            label: _done ? 'Back to log in' : (local ? 'Reset password' : 'Send reset link'),
            loading: _busy,
            onTap: _done ? () => Navigator.of(context).pop() : _submit,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/auth/auth_repository.dart';
import '../../services/feedback.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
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
    if (!_form.currentState!.validate()) return;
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
        child: Form(
          key: _form,
          child: AuthScaffold(
            title: 'Welcome back',
            subtitle: 'Log in to see who owes you\nand where your money went.',
            showBack: false,
            children: [
              ErrorBanner(_error),
              AuthField(fieldKey: const ValueKey('login-email'), controller: _email, hint: 'Email', icon: Icons.alternate_email_rounded, keyboard: TextInputType.emailAddress, action: TextInputAction.next, validator: validateEmail),
              AuthField(fieldKey: const ValueKey('login-password'), controller: _pass, hint: 'Password', icon: Icons.lock_outline_rounded, obscure: true, action: TextInputAction.done, onSubmit: _submit, validator: (v) => v.isEmpty ? 'Enter your password' : null),
              Align(
                alignment: Alignment.centerRight,
                child: Pressable(
                  onTap: () => Navigator.of(context).push(PushRoute(const ForgotPasswordScreen())),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('Forgot password?', style: TextStyle(color: Color(0xFFBDBDC2), fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              WhitePill(label: 'Log in', loading: _busy, onTap: _submit),
              const SizedBox(height: 22),
              Center(
                child: Pressable(
                  onTap: () => Navigator.of(context).push(PushRoute(const SignUpScreen())),
                  child: const Text.rich(TextSpan(children: [
                    TextSpan(text: 'New here? ', style: TextStyle(color: Color(0xFF8E8E93))),
                    TextSpan(text: 'Create an account', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  ])),
                ),
              ),
            ],
          ),
        ),
      );
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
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
    if (!_form.currentState!.validate()) return;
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
      child: Form(
        key: _form,
        child: AuthScaffold(
          title: 'Create account',
          subtitle: local ? 'Your account lives on this phone.\nNo internet needed.' : 'Sign up with your email.',
          children: [
            ErrorBanner(_error),
            AuthField(fieldKey: const ValueKey('signup-name'), controller: _name, hint: 'Your name', icon: Icons.person_outline_rounded, action: TextInputAction.next, caps: TextCapitalization.words, validator: (v) => v.trim().isEmpty ? 'Tell us your name' : null),
            AuthField(fieldKey: const ValueKey('signup-email'), controller: _email, hint: 'Email', icon: Icons.alternate_email_rounded, keyboard: TextInputType.emailAddress, action: TextInputAction.next, validator: validateEmail),
            AuthField(fieldKey: const ValueKey('signup-password'), controller: _pass, hint: 'Password (6+ characters)', icon: Icons.lock_outline_rounded, obscure: true, action: TextInputAction.done, onSubmit: _submit, validator: validatePassword),
            const SizedBox(height: 10),
            WhitePill(label: 'Create account', loading: _busy, onTap: _submit),
            const SizedBox(height: 16),
            const Text('Passwords are salted and hashed. Your entries never leave this device unless you export them.',
                textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6E6E73), fontSize: 12, height: 1.4)),
          ],
        ),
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
  final _form = GlobalKey<FormState>();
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

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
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
    final local = ref.read(authRepositoryProvider).resetMode == PasswordResetMode.recoveryCode;
    return Theme(
      data: blackTheme(),
      child: Form(
        key: _form,
        child: AuthScaffold(
          title: 'Reset password',
          subtitle: local
              ? 'Use the recovery code you saved when\nyou created your account.'
              : 'We\'ll email you a link to reset it.',
          children: [
            ErrorBanner(_error),
            if (_done)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: const Color(0x223DC48A), borderRadius: BorderRadius.circular(16)),
                child: Text(local ? 'Password changed. You can log in now.' : 'Check your inbox for the reset link.',
                    style: const TextStyle(color: Color(0xFF7FE0B5), fontWeight: FontWeight.w600)),
              ),
            AuthField(controller: _email, hint: 'Email', icon: Icons.alternate_email_rounded, keyboard: TextInputType.emailAddress, validator: validateEmail),
            if (local) ...[
              AuthField(controller: _code, hint: 'Recovery code (XXXX-XXXX-XXXX)', icon: Icons.key_rounded, caps: TextCapitalization.characters, validator: (v) => v.trim().isEmpty ? 'Enter your recovery code' : null),
              AuthField(controller: _pass, hint: 'New password', icon: Icons.lock_outline_rounded, obscure: true, validator: validatePassword),
            ],
            const SizedBox(height: 10),
            WhitePill(label: _done ? 'Back to log in' : (local ? 'Reset password' : 'Send reset link'), loading: _busy, onTap: _done ? () => Navigator.of(context).pop() : _submit),
          ],
        ),
      ),
    );
  }
}

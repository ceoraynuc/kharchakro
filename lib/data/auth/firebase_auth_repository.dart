import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';

import 'auth_config.dart';
import 'auth_repository.dart';

/// Firebase Auth (email + password). Enabled with
/// `--dart-define=AUTH_BACKEND=firebase` plus the FIREBASE_* defines; see README.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository._();

  static Future<FirebaseAuthRepository> create() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: AuthConfig.firebaseOptions());
    }
    return FirebaseAuthRepository._();
  }

  fb.FirebaseAuth get _auth => fb.FirebaseAuth.instance;

  @override
  String get backendName => 'Firebase';

  @override
  PasswordResetMode get resetMode => PasswordResetMode.email;

  AppUser _map(fb.User u) => AppUser(id: u.uid, email: u.email ?? '', name: u.displayName ?? (u.email ?? '').split('@').first);

  Future<T> _wrap<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(switch (e.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Email or password is incorrect',
        'email-already-in-use' => 'An account with this email already exists',
        'weak-password' => 'Choose a stronger password',
        'invalid-email' => 'That email looks off',
        'network-request-failed' => 'No internet connection',
        _ => e.message ?? 'Something went wrong',
      });
    }
  }

  @override
  Future<AppUser?> currentUser() async {
    final u = _auth.currentUser;
    return u == null ? null : _map(u);
  }

  @override
  Future<SignUpResult> signUp({required String name, required String email, required String password}) => _wrap(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        await cred.user!.updateDisplayName(name.trim());
        await cred.user!.reload();
        return SignUpResult(_map(_auth.currentUser ?? cred.user!));
      });

  @override
  Future<AppUser> signIn({required String email, required String password}) => _wrap(() async {
        final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
        return _map(cred.user!);
      });

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> resetPassword({required String email, String? recoveryCode, String? newPassword}) =>
      _wrap(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> deleteAccount({required String password}) => _wrap(() async {
        final u = _auth.currentUser;
        if (u == null) throw const AuthException('Not signed in');
        await u.reauthenticateWithCredential(fb.EmailAuthProvider.credential(email: u.email!, password: password));
        await u.delete();
      });
}

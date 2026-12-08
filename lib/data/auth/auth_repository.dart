/// Signed-in user as the UI sees it, regardless of backend.
class AppUser {
  const AppUser({required this.id, required this.email, required this.name});
  final String id;
  final String email;
  final String name;

  String get firstName => name.trim().isEmpty ? 'there' : name.trim().split(RegExp(r'\s+')).first;
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Result of creating an account. Local accounts get a one-time recovery
/// code (there is no email server to send reset links).
class SignUpResult {
  const SignUpResult(this.user, {this.recoveryCode});
  final AppUser user;
  final String? recoveryCode;
}

enum PasswordResetMode { recoveryCode, email }

/// Auth backend contract. The app talks only to this interface.
abstract class AuthRepository {
  String get backendName;

  /// How "forgot password" works for this backend.
  PasswordResetMode get resetMode;

  Future<AppUser?> currentUser();
  Future<SignUpResult> signUp({required String name, required String email, required String password});
  Future<AppUser> signIn({required String email, required String password});
  Future<void> signOut();

  /// Email backends send a reset link. Local backend: resets with the
  /// recovery code and [newPassword].
  Future<void> resetPassword({required String email, String? recoveryCode, String? newPassword});

  /// Deletes the account (the caller wipes local data).
  Future<void> deleteAccount({required String password});
}

String? validateEmail(String v) {
  final s = v.trim();
  if (s.isEmpty) return 'Enter your email';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'That email looks off';
  return null;
}

String? validatePassword(String v) {
  if (v.length < 6) return 'Use at least 6 characters';
  return null;
}

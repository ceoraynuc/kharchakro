import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Build-time auth configuration.
///
/// Default is the offline local account. To use Firebase, build with:
/// ```
/// flutter build apk --dart-define=AUTH_BACKEND=firebase \
///   --dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=... \
///   --dart-define=FIREBASE_SENDER_ID=... --dart-define=FIREBASE_PROJECT_ID=...
/// ```
class AuthConfig {
  static const backend = String.fromEnvironment('AUTH_BACKEND', defaultValue: 'local');
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID', defaultValue: 'com.ceoraynuc.kharchakro');

  static bool get useFirebase => backend == 'firebase' && _apiKey.isNotEmpty && _appId.isNotEmpty;

  static FirebaseOptions firebaseOptions() => FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _senderId,
        projectId: _projectId,
        iosBundleId: defaultTargetPlatform == TargetPlatform.iOS ? _iosBundleId : null,
      );
}

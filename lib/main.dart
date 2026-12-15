import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/auth/auth_config.dart';
import 'data/auth/auth_repository.dart';
import 'data/auth/firebase_auth_repository.dart';
import 'data/auth/local_auth_repository.dart';
import 'services/notification_service.dart';
import 'services/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent));
  final prefs = await SharedPreferences.getInstance();

  AuthRepository auth;
  if (AuthConfig.useFirebase) {
    auth = await FirebaseAuthRepository.create();
  } else {
    auth = LocalAuthRepository();
  }

  final notifications = NotificationService();
  await notifications.init();

  runApp(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: const KharchaKroApp(),
    ),
  );
}

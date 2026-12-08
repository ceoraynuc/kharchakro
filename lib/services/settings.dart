import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notification_plan.dart';

class AppSettings {
  const AppSettings({
    this.currency = 'PKR',
    this.themeMode = ThemeMode.dark,
    this.sounds = true,
    this.haptics = true,
    this.notifications = true,
    this.dueReminders = true,
    this.overdueNudges = true,
    this.roasts = true,
    this.appLock = false,
    this.biometrics = false,
    this.onboardingSeen = false,
    this.roastRotation = 0,
  });

  final String currency;
  final ThemeMode themeMode;
  final bool sounds;
  final bool haptics;
  final bool notifications;
  final bool dueReminders;
  final bool overdueNudges;
  final bool roasts;
  final bool appLock;
  final bool biometrics;
  final bool onboardingSeen;
  final int roastRotation;

  NotificationPrefs get notificationPrefs =>
      NotificationPrefs(enabled: notifications, dueReminders: dueReminders, overdueNudges: overdueNudges, roasts: roasts);

  AppSettings copyWith({
    String? currency,
    ThemeMode? themeMode,
    bool? sounds,
    bool? haptics,
    bool? notifications,
    bool? dueReminders,
    bool? overdueNudges,
    bool? roasts,
    bool? appLock,
    bool? biometrics,
    bool? onboardingSeen,
    int? roastRotation,
  }) =>
      AppSettings(
        currency: currency ?? this.currency,
        themeMode: themeMode ?? this.themeMode,
        sounds: sounds ?? this.sounds,
        haptics: haptics ?? this.haptics,
        notifications: notifications ?? this.notifications,
        dueReminders: dueReminders ?? this.dueReminders,
        overdueNudges: overdueNudges ?? this.overdueNudges,
        roasts: roasts ?? this.roasts,
        appLock: appLock ?? this.appLock,
        biometrics: biometrics ?? this.biometrics,
        onboardingSeen: onboardingSeen ?? this.onboardingSeen,
        roastRotation: roastRotation ?? this.roastRotation,
      );

  static AppSettings load(SharedPreferences p) => AppSettings(
        currency: p.getString('currency') ?? 'PKR',
        themeMode: p.getString('theme') == 'light' ? ThemeMode.light : ThemeMode.dark,
        sounds: p.getBool('sounds') ?? true,
        haptics: p.getBool('haptics') ?? true,
        notifications: p.getBool('notifications') ?? true,
        dueReminders: p.getBool('dueReminders') ?? true,
        overdueNudges: p.getBool('overdueNudges') ?? true,
        roasts: p.getBool('roasts') ?? true,
        appLock: p.getBool('appLock') ?? false,
        biometrics: p.getBool('biometrics') ?? false,
        onboardingSeen: p.getBool('onboardingSeen') ?? false,
        roastRotation: p.getInt('roastRotation') ?? 0,
      );

  Future<void> save(SharedPreferences p) async {
    await p.setString('currency', currency);
    await p.setString('theme', themeMode == ThemeMode.light ? 'light' : 'dark');
    await p.setBool('sounds', sounds);
    await p.setBool('haptics', haptics);
    await p.setBool('notifications', notifications);
    await p.setBool('dueReminders', dueReminders);
    await p.setBool('overdueNudges', overdueNudges);
    await p.setBool('roasts', roasts);
    await p.setBool('appLock', appLock);
    await p.setBool('biometrics', biometrics);
    await p.setBool('onboardingSeen', onboardingSeen);
    await p.setInt('roastRotation', roastRotation);
  }
}

final sharedPrefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('overridden in main'));

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => AppSettings.load(ref.read(sharedPrefsProvider));

  Future<void> update(AppSettings Function(AppSettings s) f) async {
    state = f(state);
    await state.save(ref.read(sharedPrefsProvider));
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

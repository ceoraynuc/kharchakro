import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models.dart';
import '../domain/roasts.dart';
import '../features/auth/auth_widgets.dart';
import '../features/auth/lock_and_recovery.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/home/home_screen.dart';
import '../features/ledger/ledger_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/stats/stats_screen.dart';
import '../services/notification_service.dart';
import '../services/settings.dart';
import '../ui/theme.dart';
import '../ui/widgets/basics.dart';
import 'providers.dart';

class KharchaKroApp extends ConsumerWidget {
  const KharchaKroApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return MaterialApp(
      title: 'Kharcha Kro',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      scrollBehavior: const AppleScrollBehavior(),
      themeAnimationDuration: const Duration(milliseconds: 380),
      themeAnimationCurve: Curves.easeOutCubic,
      home: const RootGate(),
    );
  }
}

/// Decides what covers the screen: splash, onboarding, auth, recovery code,
/// lock screen or the app itself.
class RootGate extends ConsumerStatefulWidget {
  const RootGate({super.key});

  @override
  ConsumerState<RootGate> createState() => _RootGateState();
}

class _RootGateState extends ConsumerState<RootGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && ref.read(settingsProvider).appLock) {
      ref.read(lockedProvider.notifier).lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final s = ref.watch(settingsProvider);
    final code = ref.watch(pendingRecoveryCodeProvider);
    final locked = ref.watch(lockedProvider);

    final Widget child;
    final String key;
    if (auth.isLoading && !auth.hasValue) {
      key = 'splash';
      child = const _Splash();
    } else if (auth.value == null) {
      if (!s.onboardingSeen) {
        key = 'onboarding';
        child = OnboardingScreen(onDone: () => ref.read(settingsProvider.notifier).update((x) => x.copyWith(onboardingSeen: true)));
      } else {
        key = 'login';
        child = const LoginScreen();
      }
    } else if (code != null) {
      key = 'code';
      child = RecoveryCodeScreen(code: code);
    } else if (locked && s.appLock) {
      key = 'lock';
      child = const LockScreen();
    } else {
      key = 'shell';
      child = const MainShell();
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(a), child: c),
      ),
      child: KeyedSubtree(key: ValueKey(key), child: child),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: const KkLogo(size: 84),
      ),
    ),
  );
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> with SingleTickerProviderStateMixin {
  int _tab = 0;
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onOpen());
  }

  @override
  void dispose() {
    _fade.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// Every app open: rotate roast lines and re-plan every notification
  /// (cancelling the previous 2/4/7-day roasts).
  Future<void> _onOpen() async {
    final ctl = ref.read(settingsProvider.notifier);
    await ctl.update((s) => s.copyWith(roastRotation: (s.roastRotation + roastDays.length) % roasts.length));
    await _reschedule();
    await _maybeAskPermission();
  }

  Future<void> _reschedule() async {
    final entries = await ref.read(ledgerProvider).entries();
    final people = await ref.read(ledgerProvider).people();
    await ref
        .read(notificationServiceProvider)
        .reschedule(entries: entries, names: {for (final p in people) p.id: p.name}, settings: ref.read(settingsProvider));
  }

  Future<void> _maybeAskPermission() async {
    if (!NotificationService.supported || !mounted) return;
    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool('askedNotifications') ?? false) return;
    await prefs.setBool('askedNotifications', true);
    if (!mounted) return;
    final yes = await showModalBottomSheet<bool>(context: context, builder: (ctx) => const _PermissionSheet());
    if (yes == true) {
      await ref.read(notificationServiceProvider).requestPermission();
      await _reschedule();
    }
  }

  void _go(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    _fade.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    // Re-plan reminders whenever the ledger or notification settings change.
    ref.listen<AsyncValue<List<Entry>>>(entriesProvider, (_, _) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 800), _reschedule);
    });
    ref.listen(settingsProvider.select((s) => (s.notifications, s.dueReminders, s.overdueNudges, s.roasts)), (_, _) => _reschedule());

    return Scaffold(
      body: Stack(
        children: [
          FadeTransition(
            opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
            child: IndexedStack(
              index: _tab,
              children: [
                HomeScreen(onSeeAll: () => _go(1)),
                const LedgerScreen(),
                const StatsScreen(),
                const SettingsScreen(),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom + 12,
            child: Center(
              child: GlassTabBar(
                index: _tab,
                onChanged: _go,
                icons: const [CupertinoIcons.house, CupertinoIcons.arrow_right_arrow_left_circle, CupertinoIcons.chart_bar, CupertinoIcons.person_crop_circle],
                activeIcons: const [
                  CupertinoIcons.house_fill,
                  CupertinoIcons.arrow_right_arrow_left_circle_fill,
                  CupertinoIcons.chart_bar_fill,
                  CupertinoIcons.person_crop_circle_fill,
                ],
                labels: const ['Home', 'Ledger', 'Stats', 'Profile'],
              ),
            ),
          ),
          // soft fade so content dissolves under the floating tab bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: MediaQuery.paddingOf(context).bottom + 70,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [context.pal.bg.withValues(alpha: 0), context.pal.bg.withValues(alpha: 0.85)],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionSheet extends StatelessWidget {
  const _PermissionSheet();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget point(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 44, child: Icon(icon, size: 28, color: p.text)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: T.headline(p.text)),
                const SizedBox(height: 2),
                Text(body, style: T.subhead(p.muted)),
              ],
            ),
          ),
        ],
      ),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 4, 28, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Stay on top of\nyour money', textAlign: TextAlign.center, style: T.title1(p.text)),
            const SizedBox(height: 26),
            point(CupertinoIcons.calendar_badge_plus, 'Due dates', 'A nudge the day before and on the day money is due.'),
            point(CupertinoIcons.exclamationmark_bubble, 'Overdue reminders', 'When someone hasn\'t paid you back, or you owe.'),
            point(CupertinoIcons.flame, 'A little roast', 'Only if you disappear for a few days. You can turn it off.'),
            const SizedBox(height: 10),
            AppleButton(label: 'Allow Notifications', onTap: () => Navigator.pop(context, true)),
            const SizedBox(height: 6),
            AppleButton(label: 'Not Now', kind: ButtonKind.plain, onTap: () => Navigator.pop(context, false)),
          ],
        ),
      ),
    );
  }
}

/// Used by tests to preload prefs.
Future<SharedPreferences> loadPrefs() => SharedPreferences.getInstance();

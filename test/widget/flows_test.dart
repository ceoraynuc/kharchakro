import 'package:drift/drift.dart' show driftRuntimeOptions, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchakro/app/app.dart';
import 'package:kharchakro/app/providers.dart';
import 'package:kharchakro/data/auth/local_auth_repository.dart';
import 'package:kharchakro/data/db/database.dart';
import 'package:kharchakro/domain/balances.dart';
import 'package:kharchakro/domain/models.dart';
import 'package:kharchakro/features/settings/settings_screen.dart';
import 'package:kharchakro/services/feedback.dart';
import 'package:kharchakro/services/notification_service.dart';
import 'package:kharchakro/services/settings.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Harness {
  Harness(this.db, this.auth, this.semantics);
  final AppDatabase db;
  final LocalAuthRepository auth;
  final SemanticsHandle semantics;
}

Future<Harness> pumpApp(WidgetTester tester, {bool signedIn = false, bool onboardingSeen = false}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  NotificationService.forceUnsupported = true;
  FeedbackService.disabledForTests = true;
  SharedPreferences.setMockInitialValues({'onboardingSeen': onboardingSeen});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  final auth = LocalAuthRepository(store: MemoryStore(), iterations: 50);
  if (signedIn) await auth.signUp(name: 'Rayyan Test', email: 'ray@test.pk', password: 'secret12');
  final semantics = tester.ensureSemantics();
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs), authRepositoryProvider.overrideWithValue(auth), databaseProvider.overrideWithValue(db)],
      child: const KharchaKroApp(),
    ),
  );
  await settle(tester);
  return Harness(db, auth, semantics);
}

/// Pumps frames for a while (the app has looping animations, so
/// pumpAndSettle would never finish).
Future<void> settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    // ignore: avoid_print
    if (const bool.fromEnvironment('PROBE')) print('frame $i');
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> finish(WidgetTester tester, Harness h) async {
  await tester.pumpWidget(const SizedBox());
  // Drift needs timers to finish closing, so pump while it closes.
  var closed = false;
  h.db.close().then((_) => closed = true);
  for (var i = 0; i < 20 && !closed; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  h.semantics.dispose();
}

void main() {
  testWidgets('onboarding → sign up → recovery code → home', (tester) async {
    final h = await pumpApp(tester);
    expect(find.text('Every rupee,\naccounted for.'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await settle(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.textContaining('Create an account', findRichText: true));
    await settle(tester);

    await tester.enterText(find.byKey(const ValueKey('signup-name')), 'Rayyan Ahmed');
    await tester.enterText(find.byKey(const ValueKey('signup-email')), 'rayyan@example.com');
    await tester.enterText(find.byKey(const ValueKey('signup-password')), 'kharcha123');
    await tester.tap(find.text('Create account').last);
    await settle(tester, 20);

    expect(find.text('Save your\nrecovery code'), findsOneWidget);
    await tester.tap(find.text('I saved it'));
    await settle(tester, 20);

    expect(find.text('Hello Rayyan'), findsWidgets);
    expect(find.text('Nothing here yet'), findsOneWidget);
    await finish(tester, h);
  });

  testWidgets('wrong password shows an error', (tester) async {
    final h = await pumpApp(tester, onboardingSeen: true);
    await h.auth.signUp(name: 'X', email: 'x@y.pk', password: 'secret12');
    await h.auth.signOut();
    await tester.enterText(find.byKey(const ValueKey('login-email')), 'x@y.pk');
    await tester.enterText(find.byKey(const ValueKey('login-password')), 'wrongpw');
    await tester.tap(find.text('Log in'));
    await settle(tester);
    expect(find.text('Email or password is incorrect'), findsOneWidget);
    await finish(tester, h);
  });

  testWidgets('lend to a new person → slide to confirm → success → balance', (tester) async {
    final h = await pumpApp(tester, signedIn: true, onboardingSeen: true);
    expect(find.text('Hello Rayyan'), findsWidgets);

    // Ledger tab → Lend
    await tester.tap(find.bySemanticsLabel('Ledger'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Lend').first);
    await settle(tester);
    expect(find.text('Lend money'), findsOneWidget);

    // choose a new person
    await tester.tap(find.text('Choose a person'));
    await settle(tester);
    await tester.tap(find.text('New person'));
    await settle(tester);
    await tester.enterText(find.byKey(const ValueKey('person-name')), 'Ali Khan');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('To Ali Khan'), findsOneWidget);

    // type 5,000 on the keypad
    for (final k in ['5', '0', '0', '0']) {
      await tester.tap(find.bySemanticsLabel(k).last);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await settle(tester, 4);
    expect(find.text('Ali will owe you Rs 5,000'), findsOneWidget);

    // slide the knob all the way
    await tester.drag(find.byKey(const ValueKey('slide-knob')), const Offset(400, 0));
    await settle(tester, 25);

    expect(find.text('Lent to Ali Khan'), findsOneWidget);
    expect(find.text('Rs 5,000.00'), findsOneWidget);

    final entries = await h.db.select(h.db.entries).get();
    expect(entries.single.amountMinor, 500000);
    expect(entries.single.kind, 'lent');

    await tester.tap(find.text('Done'));
    await settle(tester, 15);
    expect(find.text('Ledger'), findsWidgets);
    await finish(tester, h);
  });

  testWidgets('settle up clears the balance with a person', (tester) async {
    final h = await pumpApp(tester, signedIn: true, onboardingSeen: true);
    final now = DateTime.now();
    await h.db.into(h.db.people).insert(PeopleCompanion.insert(id: 'p1', name: 'Sara Ahmed', createdAt: now));
    await h.db
        .into(h.db.entries)
        .insert(EntriesCompanion.insert(id: 'e1', kind: 'lent', personId: const Value('p1'), amountMinor: 300000, category: 'Food', date: now, createdAt: now));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Ledger'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('People').first);
    await settle(tester);
    await tester.tap(find.text('Sara Ahmed'));
    await settle(tester);
    expect(find.text('Sara owes you'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Settle up'));
    await settle(tester);
    expect(find.text('Record payment'), findsOneWidget);
    await tester.drag(find.byKey(const ValueKey('slide-knob')), const Offset(400, 0));
    await settle(tester, 25);
    expect(find.text('Received from Sara Ahmed'), findsOneWidget);

    final rows = await h.db.select(h.db.entries).get();
    final list = rows.map(
      (r) => Entry(
        id: r.id,
        kind: EntryKind.values.byName(r.kind),
        personId: r.personId,
        amountMinor: r.amountMinor,
        currency: r.currency,
        category: r.category,
        date: r.date,
        createdAt: r.createdAt,
      ),
    );
    expect(balanceWith(list, 'p1', 'PKR'), 0);
    await finish(tester, h);
  });

  testWidgets('settings: switch to light theme and turn roasts off', (tester) async {
    final h = await pumpApp(tester, signedIn: true, onboardingSeen: true);
    await tester.tap(find.bySemanticsLabel('Profile'));
    await settle(tester);
    expect(find.text('Rayyan Test'), findsOneWidget);
    await tester.tap(find.byType(CupertinoSwitch).first); // Dark theme
    await settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(MainShell)));
    expect(container.read(settingsProvider).themeMode, ThemeMode.light);

    await tester.scrollUntilVisible(
      find.text('No roasts 🙅'),
      200,
      scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first,
    );
    // centre it so it is clear of the floating tab bar
    await Scrollable.ensureVisible(tester.element(find.text('No roasts 🙅')), alignment: 0.5);
    await settle(tester);
    final roastSwitch = find.descendant(
      of: find.ancestor(of: find.text('No roasts 🙅'), matching: find.byType(Row)).first,
      matching: find.byType(CupertinoSwitch),
    );
    await tester.tap(roastSwitch);
    await settle(tester);
    expect(container.read(settingsProvider).roasts, isFalse);
    await finish(tester, h);
  });
}

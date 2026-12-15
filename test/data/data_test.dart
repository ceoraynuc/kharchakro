import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharchakro/data/auth/auth_repository.dart';
import 'package:kharchakro/data/auth/local_auth_repository.dart';
import 'package:kharchakro/data/db/database.dart';
import 'package:kharchakro/data/ledger_repository.dart';
import 'package:kharchakro/data/sample_data.dart';
import 'package:kharchakro/domain/models.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('local auth', () {
    late MemoryStore store;
    late LocalAuthRepository repo;
    setUp(() {
      store = MemoryStore();
      repo = LocalAuthRepository(store: store, iterations: 500);
    });

    test('sign up stores a salted hash, never the password', () async {
      final r = await repo.signUp(name: 'Rayyan', email: 'Ray@Example.com', password: 'secret12');
      expect(r.user.email, 'ray@example.com');
      expect(r.recoveryCode, matches(RegExp(r'^[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$')));
      expect(store.map.values.join(), isNot(contains('secret12')));
      expect((await repo.currentUser())!.name, 'Rayyan');
    });

    test('sign in, wrong password, sign out', () async {
      await repo.signUp(name: 'R', email: 'r@x.io', password: 'secret12');
      await repo.signOut();
      expect(await repo.currentUser(), isNull);
      await expectLater(repo.signIn(email: 'r@x.io', password: 'nope123'), throwsA(isA<AuthException>()));
      final u = await repo.signIn(email: ' R@X.io ', password: 'secret12');
      expect(u.email, 'r@x.io');
    });

    test('duplicate email and weak password are rejected', () async {
      await repo.signUp(name: 'R', email: 'r@x.io', password: 'secret12');
      await expectLater(repo.signUp(name: 'R2', email: 'r@x.io', password: 'secret12'), throwsA(isA<AuthException>()));
      await expectLater(repo.signUp(name: 'R3', email: 'z@x.io', password: '123'), throwsA(isA<AuthException>()));
    });

    test('reset password with recovery code', () async {
      final r = await repo.signUp(name: 'R', email: 'r@x.io', password: 'secret12');
      await expectLater(repo.resetPassword(email: 'r@x.io', recoveryCode: 'AAAA-BBBB-CCCC', newPassword: 'newpass1'), throwsA(isA<AuthException>()));
      await repo.resetPassword(email: 'r@x.io', recoveryCode: r.recoveryCode!.toLowerCase(), newPassword: 'newpass1');
      await expectLater(repo.signIn(email: 'r@x.io', password: 'secret12'), throwsA(isA<AuthException>()));
      expect((await repo.signIn(email: 'r@x.io', password: 'newpass1')).name, 'R');
    });

    test('delete account needs the password', () async {
      await repo.signUp(name: 'R', email: 'r@x.io', password: 'secret12');
      await expectLater(repo.deleteAccount(password: 'wrong12'), throwsA(isA<AuthException>()));
      await repo.deleteAccount(password: 'secret12');
      expect(await repo.currentUser(), isNull);
      await expectLater(repo.signIn(email: 'r@x.io', password: 'secret12'), throwsA(isA<AuthException>()));
    });
  });

  group('ledger repository (SQLite)', () {
    late AppDatabase db;
    late LedgerRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = LedgerRepository(db);
    });
    tearDown(() => db.close());

    test('save, read, delete person cascades entries', () async {
      final (people, entries) = buildSampleData(DateTime(2026, 12, 8), 'PKR');
      for (final p in people) {
        await repo.savePerson(p);
      }
      await repo.saveEntries(entries);
      expect((await repo.people()).length, 5);
      expect((await repo.entries()).length, entries.length);
      final ali = people.first;
      await repo.deletePerson(ali.id);
      expect((await repo.entries()).any((e) => e.personId == ali.id), isFalse);
    });

    test('every field round-trips through the database', () async {
      final p = Person(id: 'p1', name: 'Ali', phone: '0300', createdAt: DateTime(2026, 1, 1));
      await repo.savePerson(p);
      final e = Entry(
        id: 'e1',
        kind: EntryKind.lent,
        personId: 'p1',
        amountMinor: 123456,
        currency: 'USD',
        category: 'Loan',
        note: 'bike, "repair"',
        date: DateTime(2026, 12, 1, 10, 30),
        place: 'Office',
        latitude: 24.86,
        longitude: 67.0,
        method: PaymentMethod.jazzcash,
        dueDate: DateTime(2026, 12, 20),
        recurrence: Recurrence.weekly,
        receiptPath: '/r.jpg',
        createdAt: DateTime(2026, 12, 1, 10, 31),
      );
      await repo.saveEntry(e);
      final back = (await repo.entries()).single;
      expect(back.toJson(), e.toJson());
    });

    test('watchEntries emits on change', () async {
      final stream = repo.watchEntries();
      final seen = <int>[];
      final sub = stream.listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await repo.saveEntry(
        Entry(id: 'x', kind: EntryKind.expense, amountMinor: 100, currency: 'PKR', category: 'Food', date: DateTime(2026), createdAt: DateTime(2026)),
      );
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [0, 1]);
    });

    test('JSON backup restores exactly; CSV escapes', () async {
      final (people, entries) = buildSampleData(DateTime(2026, 12, 8), 'PKR');
      for (final p in people) {
        await repo.savePerson(p);
      }
      await repo.saveEntries(entries);
      final json = await repo.exportJson();
      await repo.clearAll();
      expect(await repo.entries(), isEmpty);
      final (pc, ec) = await repo.importJson(json);
      expect((pc, ec), (5, entries.length));
      expect(await repo.exportJson(), isNot(isEmpty));
      await expectLater(repo.importJson('{"format":"other"}'), throwsFormatException);

      await repo.saveEntry(
        Entry(
          id: 'q',
          kind: EntryKind.expense,
          amountMinor: 100,
          currency: 'PKR',
          category: 'Food',
          note: 'a, "b"',
          date: DateTime(2026),
          createdAt: DateTime(2026),
        ),
      );
      final csv = await repo.exportCsv();
      expect(csv.split('\n').first, startsWith('Date,Type,Person,Amount'));
      expect(csv, contains('"a, ""b"""'));
    });
  });
}

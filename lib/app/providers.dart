import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/auth/auth_repository.dart';
import '../data/db/database.dart';
import '../data/ledger_repository.dart';
import '../domain/balances.dart';
import '../domain/models.dart';
import '../services/settings.dart';

const uuid = Uuid();

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final ledgerProvider = Provider<LedgerRepository>((ref) => LedgerRepository(ref.watch(databaseProvider)));

final peopleProvider = StreamProvider<List<Person>>((ref) => ref.watch(ledgerProvider).watchPeople());
final entriesProvider = StreamProvider<List<Entry>>((ref) => ref.watch(ledgerProvider).watchEntries());

final peopleByIdProvider = Provider<Map<String, Person>>((ref) {
  final list = ref.watch(peopleProvider).value ?? const [];
  return {for (final p in list) p.id: p};
});

final namesProvider = Provider<Map<String, String>>((ref) => ref.watch(peopleByIdProvider).map((k, v) => MapEntry(k, v.name)));

final totalsProvider = Provider<Totals>((ref) {
  final entries = ref.watch(entriesProvider).value ?? const [];
  final cur = ref.watch(settingsProvider.select((s) => s.currency));
  return computeTotals(entries, cur, DateTime.now());
});

/// personId -> balance in the default currency (+ owes me).
final balancesProvider = Provider<Map<String, int>>((ref) {
  final entries = ref.watch(entriesProvider).value ?? const [];
  final cur = ref.watch(settingsProvider.select((s) => s.currency));
  return personBalances(entries).map((k, v) => MapEntry(k, v[cur] ?? 0));
});

/// Debt states keyed by entry id (for Pending / Overdue tags).
final debtStatesProvider = Provider<Map<String, DebtState>>((ref) {
  final entries = ref.watch(entriesProvider).value ?? const [];
  return {for (final d in debtStates(entries)) d.entry.id: d};
});

// ---------------- auth ----------------
final authRepositoryProvider = Provider<AuthRepository>((ref) => throw UnimplementedError('overridden in main'));

class AuthController extends AsyncNotifier<AppUser?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<AppUser?> build() => _repo.currentUser();

  Future<String?> signUp(String name, String email, String password) async {
    final r = await _repo.signUp(name: name, email: email, password: password);
    state = AsyncData(r.user);
    return r.recoveryCode;
  }

  Future<void> signIn(String email, String password) async {
    final u = await _repo.signIn(email: email, password: password);
    state = AsyncData(u);
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncData(null);
  }

  Future<void> deleteAccount(String password) async {
    await _repo.deleteAccount(password: password);
    await ref.read(ledgerProvider).clearAll();
    state = const AsyncData(null);
  }
}

final authProvider = AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);

/// Recovery code to show once right after a local sign-up.
class PendingRecoveryCode extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? v) => state = v;
}

final pendingRecoveryCodeProvider = NotifierProvider<PendingRecoveryCode, String?>(PendingRecoveryCode.new);

/// Whether the app-lock screen is currently covering the app.
class LockState extends Notifier<bool> {
  @override
  bool build() => ref.read(settingsProvider).appLock;
  void lock() => state = true;
  void unlock() => state = false;
}

final lockedProvider = NotifierProvider<LockState, bool>(LockState.new);

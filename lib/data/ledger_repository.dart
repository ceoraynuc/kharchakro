import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/models.dart';
import 'db/database.dart';

/// All reads and writes of people and money entries.
class LedgerRepository {
  LedgerRepository(this.db);
  final AppDatabase db;

  // ---------- mapping ----------
  static Person _person(PersonRow r) => Person(id: r.id, name: r.name, phone: r.phone, createdAt: r.createdAt);

  static Entry _entry(EntryRow r) => Entry(
        id: r.id,
        kind: EntryKind.values.byName(r.kind),
        personId: r.personId,
        amountMinor: r.amountMinor,
        currency: r.currency,
        category: r.category,
        note: r.note,
        date: r.date,
        place: r.place,
        latitude: r.latitude,
        longitude: r.longitude,
        method: PaymentMethod.parse(r.method),
        dueDate: r.dueDate,
        recurrence: Recurrence.parse(r.recurrence),
        receiptPath: r.receiptPath,
        createdAt: r.createdAt,
      );

  static EntriesCompanion _entryRow(Entry e) => EntriesCompanion.insert(
        id: e.id,
        kind: e.kind.name,
        personId: Value(e.personId),
        amountMinor: e.amountMinor,
        currency: Value(e.currency),
        category: e.category,
        note: Value(e.note),
        date: e.date,
        place: Value(e.place),
        latitude: Value(e.latitude),
        longitude: Value(e.longitude),
        method: Value(e.method.name),
        dueDate: Value(e.dueDate),
        recurrence: Value(e.recurrence.name),
        receiptPath: Value(e.receiptPath),
        createdAt: e.createdAt,
      );

  // ---------- people ----------
  Stream<List<Person>> watchPeople() =>
      (db.select(db.people)..orderBy([(t) => OrderingTerm.asc(t.name)])).watch().map((rows) => rows.map(_person).toList());

  Future<List<Person>> people() async => (await db.select(db.people).get()).map(_person).toList();

  Future<void> savePerson(Person p) => db.into(db.people).insertOnConflictUpdate(
        PeopleCompanion.insert(id: p.id, name: p.name, phone: Value(p.phone), createdAt: p.createdAt),
      );

  Future<void> deletePerson(String id) => db.transaction(() async {
        await (db.delete(db.entries)..where((t) => t.personId.equals(id))).go();
        await (db.delete(db.people)..where((t) => t.id.equals(id))).go();
      });

  // ---------- entries ----------
  Stream<List<Entry>> watchEntries() =>
      (db.select(db.entries)..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.createdAt)]))
          .watch()
          .map((rows) => rows.map(_entry).toList());

  Future<List<Entry>> entries() async =>
      (await (db.select(db.entries)..orderBy([(t) => OrderingTerm.desc(t.date)])).get()).map(_entry).toList();

  Future<void> saveEntry(Entry e) => db.into(db.entries).insertOnConflictUpdate(_entryRow(e));

  Future<void> saveEntries(List<Entry> list) => db.batch((b) {
        for (final e in list) {
          b.insert(db.entries, _entryRow(e), mode: InsertMode.insertOrReplace);
        }
      });

  Future<void> deleteEntry(String id) => (db.delete(db.entries)..where((t) => t.id.equals(id))).go();

  Future<void> clearAll() => db.transaction(() async {
        await db.delete(db.entries).go();
        await db.delete(db.people).go();
      });

  // ---------- backup ----------
  static const backupFormat = 'kharchakro-backup';

  Future<String> exportJson() async {
    final data = {
      'format': backupFormat,
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'people': (await people()).map((p) => p.toJson()).toList(),
      'entries': (await entries()).map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Replaces all data with the backup. Throws [FormatException] on bad input.
  Future<(int, int)> importJson(String json) async {
    final decoded = jsonDecode(json);
    if (decoded is! Map || decoded['format'] != backupFormat) {
      throw const FormatException('This is not a Kharcha Kro backup file.');
    }
    final ppl = (decoded['people'] as List).cast<Map>().map((m) => Person.fromJson(m.cast<String, Object?>())).toList();
    final ents = (decoded['entries'] as List).cast<Map>().map((m) => Entry.fromJson(m.cast<String, Object?>())).toList();
    await db.transaction(() async {
      await clearAll();
      for (final p in ppl) {
        await savePerson(p);
      }
      await saveEntries(ents);
    });
    return (ppl.length, ents.length);
  }

  Future<String> exportCsv() async {
    final names = {for (final p in await people()) p.id: p.name};
    final rows = <List<String>>[
      ['Date', 'Type', 'Person', 'Amount', 'Currency', 'Category', 'Note', 'Method', 'Place', 'Due date', 'Repeats'],
      for (final e in await entries())
        [
          e.date.toIso8601String(),
          e.kind.label,
          names[e.personId] ?? '',
          (e.amountMinor / 100).toStringAsFixed(2),
          e.currency,
          e.category,
          e.note,
          e.method.label,
          e.place ?? '',
          e.dueDate?.toIso8601String().substring(0, 10) ?? '',
          e.recurrence == Recurrence.none ? '' : e.recurrence.label,
        ],
    ];
    return rows.map((r) => r.map(_csvCell).join(',')).join('\n');
  }

  static String _csvCell(String v) {
    if (v.contains(RegExp(r'[",\n]'))) return '"${v.replaceAll('"', '""')}"';
    return v;
  }
}

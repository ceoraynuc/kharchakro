import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/balances.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../services/feedback.dart';
import '../../services/settings.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/controls.dart';
import '../entry/success_screen.dart';
import '../people/person_sheets.dart';

/// I paid the whole bill; everyone else now owes me their share.
class SplitBillScreen extends ConsumerStatefulWidget {
  const SplitBillScreen({super.key});

  @override
  ConsumerState<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends ConsumerState<SplitBillScreen> {
  String _typed = '';
  final _selected = <String>{};
  bool _includeMe = true;
  final _note = TextEditingController();

  int get _total => Money.parseMinor(_typed);
  int get _ways => _selected.length + (_includeMe ? 1 : 0);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final people = ref.read(peopleByIdProvider);
    final cur = ref.read(settingsProvider).currency;
    if (_total <= 0 || _selected.isEmpty) {
      ref.read(feedbackProvider).play(Sfx.error);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter the bill and pick at least one friend', textAlign: TextAlign.center)));
      return;
    }
    final shares = splitEvenly(_total, _ways);
    final now = DateTime.now();
    final note = _note.text.trim().isEmpty ? 'Bill split' : _note.text.trim();
    final ids = _selected.toList();
    final entries = <Entry>[
      if (_includeMe)
        Entry(id: uuid.v4(), kind: EntryKind.expense, amountMinor: shares.first, currency: cur, category: 'Bill split', note: note, date: now, createdAt: now),
      for (var i = 0; i < ids.length; i++)
        Entry(
          id: uuid.v4(),
          kind: EntryKind.lent,
          personId: ids[i],
          amountMinor: shares[i + (_includeMe ? 1 : 0)],
          currency: cur,
          category: 'Bill split',
          note: note,
          date: now,
          createdAt: now,
        ),
    ];
    await ref.read(ledgerProvider).saveEntries(entries);
    await Future.delayed(const Duration(milliseconds: 600));
    ref.read(feedbackProvider).play(Sfx.success);
    if (!mounted) return;
    final summary = Entry(
      id: uuid.v4(),
      kind: EntryKind.lent,
      amountMinor: _total,
      currency: cur,
      category: 'Bill split',
      note: note,
      date: now,
      createdAt: now,
    );
    final names = ids.map((i) => people[i]?.firstName ?? '').join(', ');
    Navigator.of(context).pushReplacement(
      FadeRoute(
        SuccessScreen(
          entry: summary,
          personName: names,
          extraNote: 'Each share: ${Money.format(shares.last, cur)}${_includeMe ? ' (yours is saved as an expense)' : ''}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final people = ref.watch(peopleProvider).value ?? const <Person>[];
    final cur = ref.watch(settingsProvider).currency;
    final share = _ways == 0 ? 0 : splitEvenly(_total, _ways).last;
    return Theme(
      data: blackTheme(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    CircleIconButton(icon: CupertinoIcons.xmark, onDark: true, tooltip: 'Back', onTap: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: Text('Split Bill', textAlign: TextAlign.center, style: T.headline(Colors.white)),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4, right: 6),
                    child: Text(Currencies.of(cur).symbol, style: const TextStyle(color: Colors.white70, fontSize: 20)),
                  ),
                  Text(Money.display(_typed), style: T.money(_typed.isEmpty ? Colors.white30 : Colors.white, 58, weight: FontWeight.w600)),
                ],
              ),
              Text(
                _ways == 0 ? 'Pick who was there' : '$_ways ways · ${Money.format(share, cur)} each',
                style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 92,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _pick('Me', _includeMe, () => setState(() => _includeMe = !_includeMe), const Icon(CupertinoIcons.person_fill, color: Colors.white)),
                    for (final person in people)
                      _pick(
                        person.firstName,
                        _selected.contains(person.id),
                        () => setState(() => _selected.contains(person.id) ? _selected.remove(person.id) : _selected.add(person.id)),
                        Avatar(name: person.name, size: 52),
                      ),
                    _pick('New', false, () async {
                      final person = await showAddPersonSheet(context, ref);
                      if (person != null) setState(() => _selected.add(person.id));
                    }, const Icon(CupertinoIcons.add, color: Colors.white)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _note,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: 'What was it? e.g. Dinner at Monal'),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                  child: Keypad(onKey: (k) => setState(() => _typed = Money.applyKey(_typed, k))),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: SlideToConfirm(label: 'Slide to split ${Money.format(_total, cur)}', enabled: _total > 0 && _selected.isNotEmpty, onConfirm: _confirm),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pick(String label, bool on, VoidCallback tap, Widget child) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Pressable(
      onTap: tap,
      semanticLabel: label,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: on ? Colors.white : const Color(0xFF2A2A2E), width: 2),
            ),
            child: Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF1A1A1C)),
              child: Center(child: child),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(color: on ? Colors.white : const Color(0xFF8E8E93), fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

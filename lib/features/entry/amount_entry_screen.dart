import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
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
import '../../ui/widgets/entry_tile.dart';
import '../../ui/widgets/rolling_number.dart';
import '../people/person_sheets.dart';
import 'details_sheet.dart';
import 'entry_draft.dart';
import 'success_screen.dart';

/// Black screen: who → huge animated amount → category chips → keypad →
/// slide to confirm.
class AmountEntryScreen extends ConsumerStatefulWidget {
  const AmountEntryScreen({super.key, required this.kind, this.person, this.presetMinor, this.settlePlan});
  final EntryKind kind;
  final Person? person;
  final int? presetMinor;

  /// When settling both directions at once (see [settleUpPlan]).
  final List<(EntryKind, int)>? settlePlan;

  @override
  ConsumerState<AmountEntryScreen> createState() => _AmountEntryScreenState();
}

class _AmountEntryScreenState extends ConsumerState<AmountEntryScreen> {
  late final EntryDraft _d = EntryDraft(
    kind: widget.kind,
    person: widget.person,
    currency: ref.read(settingsProvider).currency,
    category: widget.kind.isRepayment ? 'Loan' : null,
  );
  late String _typed = widget.presetMinor == null ? '' : _minorToText(widget.presetMinor!);
  String? _shake;

  static String _minorToText(int m) => m % 100 == 0 ? '${m ~/ 100}' : (m / 100).toStringAsFixed(2);

  int get _minor => Money.parseMinor(_typed);

  void _key(String k) {
    setState(() {
      _typed = Money.applyKey(_typed, k);
      _shake = null;
    });
  }

  Future<void> _pickPerson() async {
    final p = await showPersonPicker(context, ref);
    if (p != null) setState(() => _d.person = p);
  }

  String _afterText() {
    final entries = ref.read(entriesProvider).value ?? const [];
    final cur = _d.currency;
    final amt = _minor;
    if (_d.kind.needsPerson) {
      final person = _d.person;
      if (person == null) return 'Pick who this is with';
      final now = balanceWith(entries, person.id, cur);
      final draft = Entry(
        id: '_',
        kind: _d.kind,
        personId: person.id,
        amountMinor: amt,
        currency: cur,
        category: '',
        date: DateTime.now(),
        createdAt: DateTime.now(),
      );
      final after = now + personEffect(draft);
      if (after > 0) return '${person.firstName} will owe you ${Money.format(after, cur)}';
      if (after < 0) return 'You will owe ${person.firstName} ${Money.format(after, cur)}';
      return 'All settled with ${person.firstName} after this';
    }
    final wallet = computeTotals(entries, cur, DateTime.now()).wallet;
    final draft = Entry(id: '_', kind: _d.kind, amountMinor: amt, currency: cur, category: '', date: DateTime.now(), createdAt: DateTime.now());
    final after = wallet + walletEffect(draft);
    return 'Wallet ${after < 0 ? '−' : ''}${Money.format(after, cur)} after this';
  }

  Future<void> _confirm() async {
    if (_minor <= 0) {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() => _shake = 'Enter an amount');
      return;
    }
    if (_d.kind.needsPerson && _d.person == null) {
      ref.read(feedbackProvider).play(Sfx.error);
      setState(() => _shake = 'Pick a person first');
      await _pickPerson();
      return;
    }
    final repo = ref.read(ledgerProvider);
    final plan = widget.settlePlan;
    Entry main;
    String? extra;
    if (plan != null && plan.length > 1 && widget.presetMinor == _minor) {
      // settle both directions so every debt is marked paid
      final entries = [for (final (k, amt) in plan) (_d..kind = k).build(amt)];
      await repo.saveEntries(entries);
      main = entries.first;
      extra = 'Also recorded ${Money.format(entries.last.amountMinor, entries.last.currency)} you paid back.';
    } else {
      main = _d.build(_minor);
      await repo.saveEntry(main);
    }
    await Future.delayed(const Duration(milliseconds: 650)); // let the loader breathe
    ref.read(feedbackProvider).play(Sfx.success);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(FadeRoute(SuccessScreen(entry: main, personName: _d.person?.name, extraNote: extra)));
  }

  @override
  Widget build(BuildContext context) {
    final cur = Currencies.of(_d.currency);
    final cats = Categories.forKind(_d.kind);
    final amountText = Money.display(_typed);
    final bigSize = amountText.length > 9 ? 46.0 : (amountText.length > 6 ? 56.0 : 68.0);
    final slideLabel = '${_d.kind.slideVerb} ${Money.format(_minor, _d.currency, forceDecimals: true)}';
    return Theme(
      data: blackTheme(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              // top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    CircleIconButton(icon: CupertinoIcons.xmark, onDark: true, tooltip: 'Back', onTap: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: Text(_d.kind.actionTitle, textAlign: TextAlign.center, style: T.headline(Colors.white)),
                    ),
                    CircleIconButton(
                      icon: CupertinoIcons.slider_horizontal_3,
                      onDark: true,
                      tooltip: 'Details',
                      onTap: () async {
                        await showDetailsSheet(context, _d);
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // who / what chip
              Pressable(
                onTap: _d.kind.needsPerson
                    ? _pickPerson
                    : () async {
                        await showDetailsSheet(context, _d);
                        setState(() {});
                      },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                  decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(40)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_d.kind.needsPerson && _d.person != null)
                        Avatar(name: _d.person!.name, size: 38, heroTag: 'avatar-${_d.person!.id}')
                      else
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF3A3A3C)),
                          child: Icon(_d.kind.needsPerson ? CupertinoIcons.person_add : categoryIcon(_d.category), color: Colors.white, size: 18),
                        ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_whoTitle(), style: T.subhead(Colors.white).copyWith(fontWeight: FontWeight.w600)),
                          Text(_whoSub(), style: T.caption(const Color(0x99EBEBF5))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // amount
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 6, right: 6),
                              child: Text(cur.symbol, style: T.money(const Color(0x99EBEBF5), 26, weight: FontWeight.w500)),
                            ),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontFamily: fontFamily,
                                color: _typed.isEmpty ? Colors.white30 : Colors.white,
                                fontSize: bigSize * 1.1,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -bigSize * 0.045,
                                fontFeatures: T.tabular,
                              ),
                              child: Builder(builder: (context) => PopInAmount(amountText, style: DefaultTextStyle.of(context).style)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        _shake ?? _afterText(),
                        key: ValueKey(_shake ?? 'after'),
                        style: T.footnote(_shake != null ? const Color(0xFFFF453A) : const Color(0x99EBEBF5)),
                      ),
                    ),
                  ],
                ),
              ),
              // categories
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: cats.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ChoiceChipPill(
                    dark: true,
                    label: cats[i],
                    icon: categoryIcon(cats[i]),
                    selected: _d.category == cats[i],
                    onTap: () => setState(() => _d.category = cats[i]),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // details summary
              Pressable(
                onTap: () async {
                  await showDetailsSheet(context, _d);
                  setState(() {});
                },
                child: Text(
                  '${[_d.method.label, DateFormat('d MMM').format(_d.date), if (_d.dueDate != null) 'due ${DateFormat('d MMM').format(_d.dueDate!)}', if (_d.recurrence != Recurrence.none) _d.recurrence.label, if ((_d.place ?? '').isNotEmpty) _d.place!, if (_d.note.isNotEmpty) '“${_d.note}”', if (_d.receiptPath != null) '🧾'].join('  ·  ')}   Edit details ›',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.footnote(const Color(0x99EBEBF5)).copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                  child: Keypad(onKey: _key),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: SlideToConfirm(key: const ValueKey('slide'), label: slideLabel, enabled: _minor > 0, onConfirm: _confirm),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _whoTitle() {
    final p = _d.person;
    if (!_d.kind.needsPerson) return _d.category;
    if (p == null) return 'Choose a person';
    return switch (_d.kind) {
      EntryKind.lent || EntryKind.repaidByMe => 'To ${p.name}',
      _ => 'From ${p.name}',
    };
  }

  String _whoSub() {
    if (!_d.kind.needsPerson) return '${_d.kind.label} · ${_d.method.label}';
    final p = _d.person;
    if (p == null) return 'Tap to pick or add';
    return '${_d.kind.label} · ${_d.method.label}';
  }
}

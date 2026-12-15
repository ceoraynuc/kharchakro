import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoSearchTextField;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../services/settings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';

/// Bottom sheet to create (or edit) a person. Returns the saved [Person].
Future<Person?> showAddPersonSheet(BuildContext context, WidgetRef ref, {Person? existing}) {
  return showModalBottomSheet<Person>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (ctx) => _AddPersonSheet(existing: existing),
  );
}

class _AddPersonSheet extends ConsumerStatefulWidget {
  const _AddPersonSheet({this.existing});
  final Person? existing;

  @override
  ConsumerState<_AddPersonSheet> createState() => _AddPersonSheetState();
}

class _AddPersonSheetState extends ConsumerState<_AddPersonSheet> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _phone = TextEditingController(text: widget.existing?.phone ?? '');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final phone = _phone.text.trim().isEmpty ? null : _phone.text.trim();
    final p = widget.existing?.copyWith(name: name, phone: phone) ?? Person(id: uuid.v4(), name: name, phone: phone, createdAt: DateTime.now());
    await ref.read(ledgerProvider).savePerson(p);
    if (mounted) Navigator.of(context).pop(p);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    InputDecoration plain(String hint) =>
        InputDecoration(hintText: hint, filled: false, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: ValueListenableBuilder(
              valueListenable: _name,
              builder: (_, v, _) => SheetBar(
                title: widget.existing == null ? 'New Contact' : 'Edit Contact',
                leading: TextAction('Cancel', onTap: () => Navigator.pop(context)),
                trailing: TextAction(widget.existing == null ? 'Add' : 'Save', bold: true, onTap: v.text.trim().isEmpty ? null : _save),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder(
            valueListenable: _name,
            builder: (_, v, _) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: v.text.trim().isEmpty
                  ? Container(
                      key: const ValueKey('empty'),
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: p.fill),
                      child: Icon(CupertinoIcons.person_fill, size: 46, color: p.muted),
                    )
                  : Avatar(key: const ValueKey('avatar'), name: v.text, size: 92),
            ),
          ),
          const SizedBox(height: 20),
          InsetGroup(
            dividerIndent: 16,
            children: [
              TextField(
                key: const ValueKey('person-name'),
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: T.body(p.text),
                decoration: plain('Name'),
                onSubmitted: (_) => _save(),
              ),
              TextField(controller: _phone, keyboardType: TextInputType.phone, style: T.body(p.text), decoration: plain('WhatsApp number (optional)')),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
            child: Text('Add a number to send reminders straight to WhatsApp.', style: T.footnote(p.muted)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: AppleButton(label: 'Save', onTap: _save),
          ),
        ],
      ),
    );
  }
}

/// Picks a person (with a "New" option). Used by the amount screen.
Future<Person?> showPersonPicker(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<Person>(context: context, isScrollControlled: true, builder: (ctx) => const _PersonPicker());
}

class _PersonPicker extends ConsumerStatefulWidget {
  const _PersonPicker();

  @override
  ConsumerState<_PersonPicker> createState() => _PersonPickerState();
}

class _PersonPickerState extends ConsumerState<_PersonPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final all = ref.watch(peopleProvider).value ?? const <Person>[];
    final people = all.where((x) => x.name.toLowerCase().contains(_q.toLowerCase())).toList();
    final balances = ref.watch(balancesProvider);
    final cur = ref.watch(settingsProvider).currency;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Who is it with?', style: T.title3(p.text)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: CupertinoSearchTextField(
              onChanged: (v) => setState(() => _q = v),
              style: T.body(p.text),
              backgroundColor: p.fill,
              placeholderStyle: T.body(p.muted),
            ),
          ),
          InsetGroup(
            children: [
              GroupRow(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: p.fill),
                  child: Icon(CupertinoIcons.add, color: p.text, size: 20),
                ),
                title: 'New person',
                chevron: false,
                onTap: () async {
                  final created = await showAddPersonSheet(context, ref);
                  if (created != null && context.mounted) Navigator.of(context).pop(created);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Flexible(
            child: SingleChildScrollView(
              child: people.isEmpty
                  ? const SizedBox()
                  : InsetGroup(
                      dividerIndent: 70,
                      children: [
                        for (final person in people)
                          GroupRow(
                            leading: Avatar(name: person.name, size: 40),
                            title: person.name,
                            subtitle: _balanceText(balances[person.id] ?? 0, cur),
                            chevron: false,
                            onTap: () => Navigator.of(context).pop(person),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

String _balanceText(int b, String cur) {
  if (b > 0) return 'Owes you ${Money.format(b, cur)}';
  if (b < 0) return 'You owe ${Money.format(b, cur)}';
  return 'All settled';
}

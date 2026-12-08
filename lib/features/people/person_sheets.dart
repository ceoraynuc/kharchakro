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
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    final p = widget.existing?.copyWith(name: name, phone: _phone.text.trim().isEmpty ? null : _phone.text.trim()) ??
        Person(id: uuid.v4(), name: name, phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(), createdAt: DateTime.now());
    await ref.read(ledgerProvider).savePerson(p);
    if (mounted) Navigator.of(context).pop(p);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ValueListenableBuilder(
            valueListenable: _name,
            builder: (_, v, _) => Avatar(name: v.text.isEmpty ? '?' : v.text, size: 56),
          ),
          const SizedBox(width: 14),
          Text(widget.existing == null ? 'New person' : 'Edit person', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
        ]),
        const SizedBox(height: 18),
        TextField(
          key: const ValueKey('person-name'),
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: 'Name, e.g. Ali Khan', errorText: _error),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(hintText: 'WhatsApp number (optional), e.g. 03001234567'),
        ),
        const SizedBox(height: 18),
        PillButton(label: 'Save', onTap: _save),
      ]),
    );
  }
}

/// Picks a person (with a "New" option). Used by the amount screen.
Future<Person?> showPersonPicker(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<Person>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => const _PersonPicker(),
  );
}

class _PersonPicker extends ConsumerWidget {
  const _PersonPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final people = ref.watch(peopleProvider).value ?? const [];
    final balances = ref.watch(balancesProvider);
    final cur = ref.watch(settingsProvider).currency;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text('Who is it with?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
        ),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.muted)),
            child: Icon(Icons.add_rounded, color: p.text),
          ),
          title: Text('New person', style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
          onTap: () async {
            final created = await showAddPersonSheet(context, ref);
            if (created != null && context.mounted) Navigator.of(context).pop(created);
          },
        ),
        Flexible(
          child: ListView(shrinkWrap: true, children: [
            for (final person in people)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: Avatar(name: person.name, size: 46),
                title: Text(person.name, style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                subtitle: Text(_balanceText(balances[person.id] ?? 0, cur), style: TextStyle(color: p.muted, fontSize: 12.5)),
                onTap: () => Navigator.of(context).pop(person),
              ),
          ]),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }
}

String _balanceText(int b, String cur) {
  if (b > 0) return 'Owes you ${Money.format(b, cur)}';
  if (b < 0) return 'You owe ${Money.format(b, cur)}';
  return 'All settled';
}

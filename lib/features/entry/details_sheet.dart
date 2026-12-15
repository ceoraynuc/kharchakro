import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDatePicker, CupertinoDatePickerMode, CupertinoIcons, CupertinoTheme, CupertinoThemeData;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/basics.dart';
import '../../ui/widgets/controls.dart';
import 'entry_draft.dart';

/// Everything beyond amount + category: note, when, where, how, due date,
/// repeat, currency and receipt photo.
Future<void> showDetailsSheet(BuildContext context, EntryDraft draft) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (_) => _DetailsSheet(draft: draft),
  );
}

/// iOS wheel date picker in a sheet.
Future<DateTime?> pickDateWheel(
  BuildContext context,
  DateTime initial, {
  CupertinoDatePickerMode mode = CupertinoDatePickerMode.dateAndTime,
  String title = 'Date',
}) {
  var value = initial;
  return showModalBottomSheet<DateTime>(
    context: context,
    showDragHandle: false,
    builder: (ctx) {
      final pal = ctx.pal;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SheetBar(
                title: title,
                leading: TextAction('Cancel', onTap: () => Navigator.pop(ctx)),
                trailing: TextAction('Done', bold: true, onTap: () => Navigator.pop(ctx, value)),
              ),
            ),
            SizedBox(
              height: 230,
              child: CupertinoTheme(
                data: CupertinoThemeData(
                  brightness: pal.brightness,
                  textTheme: CupertinoTheme.of(ctx).textTheme.copyWith(dateTimePickerTextStyle: T.title3(pal.text).copyWith(fontWeight: FontWeight.w400)),
                ),
                child: CupertinoDatePicker(mode: mode, initialDateTime: initial, onDateTimeChanged: (d) => value = d, use24hFormat: false),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _DetailsSheet extends StatefulWidget {
  const _DetailsSheet({required this.draft});
  final EntryDraft draft;

  @override
  State<_DetailsSheet> createState() => _DetailsSheetState();
}

class _DetailsSheetState extends State<_DetailsSheet> {
  EntryDraft get d => widget.draft;
  late final _note = TextEditingController(text: d.note);
  late final _place = TextEditingController(text: d.place ?? '');
  bool _locating = false;
  String? _locError;

  @override
  void dispose() {
    d.note = _note.text;
    d.place = _place.text;
    _note.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final v = await pickDateWheel(context, d.date, title: 'When');
    if (v != null) setState(() => d.date = v);
  }

  Future<void> _pickDue() async {
    final v = await pickDateWheel(context, d.dueDate ?? DateTime.now().add(const Duration(days: 7)), mode: CupertinoDatePickerMode.date, title: 'Pay back by');
    if (v != null) setState(() => d.dueDate = DateTime(v.year, v.month, v.day));
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locError = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw 'Location is turned off';
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) throw 'Location permission denied';
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 15)),
      );
      d.latitude = pos.latitude;
      d.longitude = pos.longitude;
      if (_place.text.trim().isEmpty) _place.text = 'Pinned location';
    } catch (e) {
      _locError = '$e';
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _receipt(ImageSource source) async {
    try {
      final img = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 80);
      if (img == null) return;
      var path = img.path;
      if (!kIsWeb) {
        final dir = await getApplicationDocumentsDirectory();
        final dest = p.join(dir.path, 'receipts', '${DateTime.now().millisecondsSinceEpoch}${p.extension(img.path)}');
        await Directory(p.dirname(dest)).create(recursive: true);
        await img.saveTo(dest);
        path = dest;
      }
      setState(() => d.receiptPath = path);
    } catch (e) {
      if (mounted) toast(context, 'Could not attach photo');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    InputDecoration plain(String hint) =>
        InputDecoration(hintText: hint, filled: false, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 4));
    Widget fieldRow(IconData icon, Widget field, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: pal.muted),
          const SizedBox(width: 14),
          Expanded(child: field),
          ?trailing,
        ],
      ),
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: SheetBar(
              title: 'Details',
              trailing: TextAction('Done', bold: true, onTap: () => Navigator.pop(context)),
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + 30, top: 8),
              children: [
                InsetGroup(
                  dividerIndent: 50,
                  children: [
                    fieldRow(
                      CupertinoIcons.text_alignleft,
                      TextField(controller: _note, style: T.body(pal.text), decoration: plain('Note'), maxLines: 3, minLines: 1),
                    ),
                    GroupRow(
                      leading: Icon(CupertinoIcons.clock, size: 20, color: pal.muted),
                      title: 'When',
                      value: DateFormat('d MMM, h:mm a').format(d.date),
                      onTap: _pickDate,
                    ),
                    fieldRow(
                      CupertinoIcons.location,
                      TextField(controller: _place, style: T.body(pal.text), decoration: plain('Where')),
                      trailing: kIsWeb
                          ? null
                          : Tappable(
                              onTap: _locating ? null : _locate,
                              semanticLabel: 'Use current location',
                              child: _locating
                                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                  : Icon(d.latitude != null ? CupertinoIcons.location_fill : CupertinoIcons.location_circle, color: pal.blue, size: 24),
                            ),
                    ),
                  ],
                ),
                if (d.latitude != null || _locError != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 6, 32, 0),
                    child: Text(
                      _locError ?? 'Pinned at ${d.latitude!.toStringAsFixed(4)}, ${d.longitude!.toStringAsFixed(4)}',
                      style: T.footnote(_locError != null ? pal.red : pal.muted),
                    ),
                  ),
                const GroupHeader('Paid with'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in PaymentMethod.values) ChoiceChipPill(label: m.label, selected: d.method == m, onTap: () => setState(() => d.method = m)),
                    ],
                  ),
                ),
                if (d.kind.isDebt) ...[
                  const GroupHeader('Reminder'),
                  InsetGroup(
                    footer: 'You\'ll get a reminder the day before and on the day.',
                    dividerIndent: 16,
                    children: [
                      GroupRow(
                        title: 'Due date',
                        trailing: AppleSwitch(
                          value: d.dueDate != null,
                          onChanged: (v) => setState(() => d.dueDate = v ? DateTime.now().add(const Duration(days: 7)) : null),
                        ),
                      ),
                      if (d.dueDate != null) GroupRow(title: 'Pay back by', value: DateFormat('EEE d MMM yyyy').format(d.dueDate!), onTap: _pickDue),
                    ],
                  ),
                ],
                const GroupHeader('Repeat'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppleSegmented(
                    labels: const ['Never', 'Weekly', 'Monthly'],
                    index: Recurrence.values.indexOf(d.recurrence),
                    onChanged: (i) => setState(() => d.recurrence = Recurrence.values[i]),
                  ),
                ),
                const GroupHeader('Currency'),
                SizedBox(
                  height: 40,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final c in Currencies.all)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChipPill(label: c.code, selected: d.currency == c.code, onTap: () => setState(() => d.currency = c.code)),
                        ),
                    ],
                  ),
                ),
                const GroupHeader('Receipt'),
                InsetGroup(
                  dividerIndent: 50,
                  children: [
                    if (d.receiptPath != null)
                      GroupRow(
                        leading: Icon(CupertinoIcons.doc_text_fill, color: pal.green, size: 22),
                        title: 'Photo attached',
                        trailing: TextAction('Remove', color: pal.red, onTap: () => setState(() => d.receiptPath = null)),
                      )
                    else ...[
                      if (!kIsWeb)
                        GroupRow(
                          leading: Icon(CupertinoIcons.camera, color: pal.text, size: 22),
                          title: 'Take Photo',
                          chevron: false,
                          onTap: () => _receipt(ImageSource.camera),
                        ),
                      GroupRow(
                        leading: Icon(CupertinoIcons.photo, color: pal.text, size: 22),
                        title: 'Choose from Library',
                        chevron: false,
                        onTap: () => _receipt(ImageSource.gallery),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

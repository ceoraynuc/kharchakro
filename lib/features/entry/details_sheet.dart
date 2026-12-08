import 'dart:io';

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
    builder: (_) => _DetailsSheet(draft: draft),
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
    final date = await showDatePicker(context: context, initialDate: d.date, firstDate: DateTime(2015), lastDate: DateTime(2100));
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(d.date));
    setState(() => d.date = DateTime(date.year, date.month, date.day, time?.hour ?? d.date.hour, time?.minute ?? d.date.minute));
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: d.dueDate ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(2100),
      helpText: 'When should it be paid back?',
    );
    if (date != null) setState(() => d.dueDate = date);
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
      final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 15)));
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not attach photo: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: pal.muted, letterSpacing: 0.2)),
        );
    Widget row(IconData icon, String title, String value, VoidCallback onTap, {VoidCallback? onClear}) => Pressable(
          onTap: onTap,
          scale: 0.98,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: pal.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: pal.border)),
            child: Row(children: [
              Icon(icon, size: 20, color: pal.text),
              const SizedBox(width: 12),
              Text(title, style: TextStyle(color: pal.text, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(value, style: TextStyle(color: pal.muted, fontWeight: FontWeight.w600)),
              if (onClear != null) ...[
                const SizedBox(width: 6),
                GestureDetector(onTap: onClear, child: Icon(Icons.close_rounded, size: 18, color: pal.muted)),
              ],
            ]),
          ),
        );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 28),
        children: [
          Text('Details', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: pal.text)),
          label('NOTE'),
          TextField(controller: _note, decoration: const InputDecoration(hintText: 'What was it for?'), maxLines: 2, minLines: 1),
          label('WHEN'),
          row(Icons.event_rounded, 'Date & time', DateFormat('d MMM, h:mm a').format(d.date), _pickDate),
          label('WHERE'),
          TextField(
            controller: _place,
            decoration: InputDecoration(
              hintText: 'Place, e.g. Dhaba near office',
              suffixIcon: kIsWeb
                  ? null
                  : IconButton(
                      tooltip: 'Use current location',
                      icon: _locating
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(d.latitude != null ? Icons.my_location_rounded : Icons.location_searching_rounded, color: pal.text),
                      onPressed: _locating ? null : _locate,
                    ),
            ),
          ),
          if (d.latitude != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text('📍 ${d.latitude!.toStringAsFixed(4)}, ${d.longitude!.toStringAsFixed(4)}', style: TextStyle(color: pal.muted, fontSize: 12)),
            ),
          if (_locError != null)
            Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text(_locError!, style: TextStyle(color: pal.red, fontSize: 12))),
          label('HOW'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in PaymentMethod.values)
              ChoiceChipPill(label: m.label, selected: d.method == m, onTap: () => setState(() => d.method = m)),
          ]),
          if (d.kind.isDebt) ...[
            label('DUE DATE'),
            row(Icons.alarm_rounded, 'Pay back by', d.dueDate == null ? 'No due date' : DateFormat('d MMM yyyy').format(d.dueDate!), _pickDue,
                onClear: d.dueDate == null ? null : () => setState(() => d.dueDate = null)),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text('You\'ll get a reminder the day before and on the day.', style: TextStyle(color: pal.muted, fontSize: 12)),
            ),
          ],
          label('REPEAT'),
          Wrap(spacing: 8, children: [
            for (final r in Recurrence.values)
              ChoiceChipPill(label: r.label, selected: d.recurrence == r, onTap: () => setState(() => d.recurrence = r)),
          ]),
          label('CURRENCY'),
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final c in Currencies.all)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChipPill(label: c.code, selected: d.currency == c.code, onTap: () => setState(() => d.currency = c.code)),
                ),
            ]),
          ),
          label('RECEIPT'),
          if (d.receiptPath != null)
            row(Icons.receipt_rounded, 'Photo attached', 'Remove', () => setState(() => d.receiptPath = null))
          else
            Row(children: [
              if (!kIsWeb) ...[
                Expanded(child: PillButton(label: 'Camera', icon: Icons.photo_camera_outlined, inverted: true, onTap: () => _receipt(ImageSource.camera))),
                const SizedBox(width: 10),
              ],
              Expanded(child: PillButton(label: 'Gallery', icon: Icons.photo_outlined, inverted: true, onTap: () => _receipt(ImageSource.gallery))),
            ]),
          const SizedBox(height: 24),
          PillButton(label: 'Done', onTap: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}

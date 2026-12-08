import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../data/sample_data.dart';
import '../../domain/money.dart';
import '../../services/app_lock.dart';
import '../../services/notification_service.dart';
import '../../services/settings.dart';
import '../../ui/routes.dart';
import '../../ui/theme.dart';
import '../../ui/widgets/avatar.dart';
import '../../ui/widgets/basics.dart';
import '../people/people_screen.dart';
import 'notifications_preview_screen.dart';
import 'pin_setup_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final s = ref.watch(settingsProvider);
    final ctl = ref.read(settingsProvider.notifier);
    final user = ref.watch(authProvider).value;
    final auth = ref.watch(authRepositoryProvider);
    final top = MediaQuery.paddingOf(context).top;

    void snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

    Future<void> shareFile(String name, String mime, String content) async {
      final bytes = Uint8List.fromList(utf8.encode(content));
      await SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes, mimeType: mime, name: name)], fileNameOverrides: [name], subject: name));
    }

    return CustomScrollView(slivers: [
      SliverToBoxAdapter(
        child: Container(
          decoration: BoxDecoration(color: p.header, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30))),
          padding: EdgeInsets.fromLTRB(20, top + 14, 20, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Profile', style: TextStyle(color: p.onHeader, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
            const SizedBox(height: 18),
            Row(children: [
              Avatar(name: user?.name ?? '?', size: 60),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user?.name ?? '', style: TextStyle(color: p.onHeader, fontSize: 19, fontWeight: FontWeight.w700)),
                  Text(user?.email ?? '', style: TextStyle(color: p.onHeaderMuted, fontSize: 13)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: p.headerChip, borderRadius: BorderRadius.circular(10)),
                    child: Text('Account: ${auth.backendName}', style: TextStyle(color: p.onHeaderMuted, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
            ]),
          ]),
        ),
      ),
      _group(context, 'General', [
        _tile(context, Icons.payments_outlined, 'Currency', trailing: '${s.currency} (${Currencies.of(s.currency).symbol})', onTap: () async {
          final c = await showModalBottomSheet<String>(
            context: context,
            builder: (ctx) => SafeArea(
              child: ListView(shrinkWrap: true, children: [
                for (final c in Currencies.all)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                    title: Text('${c.name} (${c.code})', style: TextStyle(color: ctx.pal.text, fontWeight: FontWeight.w600)),
                    trailing: c.code == s.currency ? Icon(Icons.check_rounded, color: ctx.pal.text) : Text(c.symbol, style: TextStyle(color: ctx.pal.muted)),
                    onTap: () => Navigator.pop(ctx, c.code),
                  ),
              ]),
            ),
          );
          if (c != null) ctl.update((x) => x.copyWith(currency: c));
        }),
        _switch(context, Icons.dark_mode_outlined, 'Dark theme', s.themeMode == ThemeMode.dark,
            (v) => ctl.update((x) => x.copyWith(themeMode: v ? ThemeMode.dark : ThemeMode.light))),
        _switch(context, Icons.volume_up_outlined, 'Sounds', s.sounds, (v) => ctl.update((x) => x.copyWith(sounds: v))),
        _switch(context, Icons.vibration_rounded, 'Haptics', s.haptics, (v) => ctl.update((x) => x.copyWith(haptics: v))),
        _tile(context, Icons.groups_2_outlined, 'People', onTap: () => Navigator.of(context).push(PushRoute(const PeopleScreen()))),
      ]),
      _group(context, 'Notifications', [
        _switch(context, Icons.notifications_outlined, 'Notifications', s.notifications, (v) async {
          if (v) {
            final r = await ref.read(notificationServiceProvider).requestPermission();
            if (r == PermissionState.denied) snack('Allow notifications for Kharcha Kro in your phone settings');
          }
          ctl.update((x) => x.copyWith(notifications: v));
        }),
        _switch(context, Icons.event_outlined, 'Due date reminders', s.dueReminders, s.notifications ? (v) => ctl.update((x) => x.copyWith(dueReminders: v)) : null),
        _switch(context, Icons.error_outline_rounded, 'Overdue nudges', s.overdueNudges, s.notifications ? (v) => ctl.update((x) => x.copyWith(overdueNudges: v)) : null),
        _switch(context, Icons.local_fire_department_outlined, 'No roasts 🙅', !s.roasts, s.notifications ? (v) => ctl.update((x) => x.copyWith(roasts: !v)) : null,
            subtitle: 'Turns off the cheeky "you haven\'t opened the app" messages'),
        _tile(context, Icons.visibility_outlined, 'Preview scheduled notifications',
            onTap: () => Navigator.of(context).push(PushRoute(const NotificationsPreviewScreen()))),
      ]),
      _group(context, 'Security', [
        _switch(context, Icons.lock_outline_rounded, 'App lock (PIN)', s.appLock, (v) async {
          if (v) {
            final ok = await Navigator.of(context).push<bool>(SlideUpRoute(const PinSetupScreen()));
            if (ok == true) ctl.update((x) => x.copyWith(appLock: true));
          } else {
            await ref.read(appLockProvider).clearPin();
            ctl.update((x) => x.copyWith(appLock: false, biometrics: false));
          }
        }),
        if (!kIsWeb)
          _switch(context, Icons.fingerprint_rounded, 'Unlock with biometrics', s.biometrics, s.appLock
              ? (v) async {
                  if (v && !await ref.read(appLockProvider).biometricsAvailable()) {
                    snack('No fingerprint or face unlock set up on this phone');
                    return;
                  }
                  ctl.update((x) => x.copyWith(biometrics: v));
                }
              : null),
      ]),
      _group(context, 'Your data', [
        _tile(context, Icons.table_view_outlined, 'Export CSV', onTap: () async {
          final csv = await ref.read(ledgerProvider).exportCsv();
          await shareFile('kharchakro-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.csv', 'text/csv', csv);
        }),
        _tile(context, Icons.backup_outlined, 'Back up (JSON)', onTap: () async {
          final json = await ref.read(ledgerProvider).exportJson();
          await shareFile('kharchakro-backup-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.json', 'application/json', json);
        }),
        _tile(context, Icons.settings_backup_restore_rounded, 'Restore from backup', onTap: () async {
          final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
          if (files.isEmpty) return;
          final f = files.first;
          try {
            final bytes = await f.xFile.readAsBytes();
            if (!context.mounted) return;
            final ok = await _confirm(context, 'Replace all data?', 'Everything currently in the app will be replaced by the backup.');
            if (!ok) return;
            final (pc, ec) = await ref.read(ledgerProvider).importJson(utf8.decode(bytes));
            snack('Restored $pc people and $ec entries');
          } on FormatException catch (e) {
            snack(e.message);
          }
        }),
        _tile(context, Icons.auto_awesome_outlined, 'Try with sample data', onTap: () async {
          final ok = await _confirm(context, 'Load sample data?', 'Adds 5 fictional people and a few months of example entries so you can explore. You can delete them later.');
          if (!ok) return;
          final (people, entries) = buildSampleData(DateTime.now(), s.currency);
          final repo = ref.read(ledgerProvider);
          for (final x in people) {
            await repo.savePerson(x);
          }
          await repo.saveEntries(entries);
          snack('Sample data added');
        }),
      ]),
      _group(context, 'Account', [
        _tile(context, Icons.logout_rounded, 'Sign out', onTap: () async {
          if (await _confirm(context, 'Sign out?', 'Your data stays on this phone.')) {
            ref.read(authProvider.notifier).signOut();
          }
        }),
        _tile(context, Icons.delete_forever_outlined, 'Delete account', danger: true, onTap: () => _deleteAccount(context, ref)),
      ]),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 130),
          child: Text(
            'Kharcha Kro 1.0 · Everything is stored on this phone.\nSounds are original and CC0. Font: Plus Jakarta Sans (SIL OFL).',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted, fontSize: 12, height: 1.5),
          ),
        ),
      ),
    ]);
  }

  static Widget _group(BuildContext context, String title, List<Widget> children) {
    final p = context.pal;
    return SliverToBoxAdapter(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          child: Text(title.toUpperCase(), style: TextStyle(color: p.muted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.border)),
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i != children.length - 1) Padding(padding: const EdgeInsets.only(left: 56), child: Divider(color: p.border, height: 1)),
            ],
          ]),
        ),
      ]),
    );
  }

  static Widget _tile(BuildContext context, IconData icon, String title, {String? trailing, VoidCallback? onTap, bool danger = false}) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      semanticLabel: title,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(children: [
          Icon(icon, size: 22, color: danger ? p.red : p.text),
          const SizedBox(width: 18),
          Expanded(child: Text(title, style: TextStyle(color: danger ? p.red : p.text, fontWeight: FontWeight.w600, fontSize: 15))),
          if (trailing != null) Text(trailing, style: TextStyle(color: p.muted, fontSize: 13.5)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: p.faint),
        ]),
      ),
    );
  }

  static Widget _switch(BuildContext context, IconData icon, String title, bool value, ValueChanged<bool>? onChanged, {String? subtitle}) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 10, 6),
      child: Row(children: [
        Icon(icon, size: 22, color: onChanged == null ? p.faint : p.text),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(color: onChanged == null ? p.faint : p.text, fontWeight: FontWeight.w600, fontSize: 15)),
            if (subtitle != null) Text(subtitle, style: TextStyle(color: p.muted, fontSize: 12)),
          ]),
        ),
        Switch(value: value, onChanged: onChanged),
      ]),
    );
  }

  static Future<bool> _confirm(BuildContext context, String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Continue')),
          ],
        ),
      ) ??
      false;

  static Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final pass = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setState) => AlertDialog(
          title: const Text('Delete account?'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('This removes your account and every entry on this phone. It cannot be undone.'),
            const SizedBox(height: 14),
            TextField(controller: pass, obscureText: true, decoration: InputDecoration(hintText: 'Password', errorText: error)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
            TextButton(
              onPressed: () async {
                try {
                  await ref.read(authProvider.notifier).deleteAccount(pass.text);
                  if (d.mounted) Navigator.pop(d);
                } catch (e) {
                  setState(() => error = '$e');
                }
              },
              child: Text('Delete', style: TextStyle(color: context.pal.red)),
            ),
          ],
        ),
      ),
    );
  }
}

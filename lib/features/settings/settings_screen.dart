import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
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

// Settings-app badge colours.
const _gray = Color(0xFF8E8E93);
const _green = Color(0xFF34C759);
const _red = Color(0xFFFF3B30);
const _blue = Color(0xFF007AFF);
const _indigo = Color(0xFF5856D6);
const _orange = Color(0xFFFF9500);
const _pink = Color(0xFFFF2D55);
const _teal = Color(0xFF30B0C7);
const _graphite = Color(0xFF3A3A3C);

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final s = ref.watch(settingsProvider);
    final ctl = ref.read(settingsProvider.notifier);
    final user = ref.watch(authProvider).value;
    final auth = ref.watch(authRepositoryProvider);

    Future<void> shareFile(String name, String mime, String content) async {
      final bytes = Uint8List.fromList(utf8.encode(content));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: mime, name: name)],
          fileNameOverrides: [name],
          subject: name,
        ),
      );
    }

    Widget sw(IconData icon, Color color, String title, bool value, ValueChanged<bool>? onChanged, {String? subtitle}) => GroupRow(
      leading: IconBadge(icon, color: onChanged == null ? color.withValues(alpha: 0.4) : color),
      title: title,
      subtitle: subtitle,
      titleStyle: T.body(onChanged == null ? p.faint : p.text),
      trailing: AppleSwitch(value: value, onChanged: onChanged),
    );

    Widget nav(IconData icon, Color color, String title, VoidCallback onTap, {String? value, bool destructive = false}) => GroupRow(
      leading: IconBadge(icon, color: color),
      title: title,
      value: value,
      destructive: destructive,
      onTap: onTap,
    );

    const indent = 60.0;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return LargeTitlePage(
      title: 'Profile',
      slivers: [
        // account card
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: InsetGroup(
              children: [
                GroupRow(
                  minHeight: 84,
                  leading: Avatar(name: user?.name ?? '?', size: 60),
                  title: user?.name ?? '',
                  titleStyle: T.title3(p.text),
                  subtitle: '${user?.email ?? ''}\nAccount ${auth.backendName.toLowerCase()}',
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: GroupHeader('General')),
        SliverToBoxAdapter(
          child: InsetGroup(
            dividerIndent: indent,
            children: [
              nav(CupertinoIcons.money_dollar, _green, 'Currency', () async {
                final c = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  builder: (ctx) => SafeArea(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SheetBar(
                            title: 'Currency',
                            trailing: TextAction('Done', bold: true, onTap: () => Navigator.pop(ctx)),
                          ),
                          const SizedBox(height: 8),
                          Flexible(
                            child: SingleChildScrollView(
                              child: InsetGroup(
                                children: [
                                  for (final c in Currencies.all)
                                    GroupRow(
                                      title: c.name,
                                      subtitle: c.code,
                                      value: c.symbol,
                                      trailing: c.code == s.currency
                                          ? Icon(CupertinoIcons.checkmark_alt, color: ctx.pal.text, size: 20)
                                          : const SizedBox(width: 20),
                                      onTap: () => Navigator.pop(ctx, c.code),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                );
                if (c != null) ctl.update((x) => x.copyWith(currency: c));
              }, value: '${s.currency} (${Currencies.of(s.currency).symbol})'),
              sw(
                CupertinoIcons.moon_fill,
                _indigo,
                'Dark Appearance',
                s.themeMode == ThemeMode.dark,
                (v) => ctl.update((x) => x.copyWith(themeMode: v ? ThemeMode.dark : ThemeMode.light)),
              ),
              sw(CupertinoIcons.speaker_2_fill, _pink, 'Sounds', s.sounds, (v) => ctl.update((x) => x.copyWith(sounds: v))),
              sw(CupertinoIcons.waveform, _graphite, 'Haptics', s.haptics, (v) => ctl.update((x) => x.copyWith(haptics: v))),
              nav(CupertinoIcons.person_2_fill, _blue, 'People', () => Navigator.of(context).push(PushRoute(const PeopleScreen()))),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: GroupHeader('Notifications')),
        SliverToBoxAdapter(
          child: InsetGroup(
            dividerIndent: indent,
            footer: 'Roasts only arrive if you don\'t open the app for 2, 4 or 7 days. They tease the habit, never your money.',
            children: [
              sw(CupertinoIcons.bell_fill, _red, 'Notifications', s.notifications, (v) async {
                if (v) {
                  final r = await ref.read(notificationServiceProvider).requestPermission();
                  if (r == PermissionState.denied && context.mounted) toast(context, 'Allow notifications in your phone settings');
                }
                ctl.update((x) => x.copyWith(notifications: v));
              }),
              sw(
                CupertinoIcons.calendar,
                _orange,
                'Due Date Reminders',
                s.dueReminders,
                s.notifications ? (v) => ctl.update((x) => x.copyWith(dueReminders: v)) : null,
              ),
              sw(
                CupertinoIcons.exclamationmark_circle_fill,
                _red,
                'Overdue Nudges',
                s.overdueNudges,
                s.notifications ? (v) => ctl.update((x) => x.copyWith(overdueNudges: v)) : null,
              ),
              sw(CupertinoIcons.flame_fill, _orange, 'No roasts 🙅', !s.roasts, s.notifications ? (v) => ctl.update((x) => x.copyWith(roasts: !v)) : null),
              nav(
                CupertinoIcons.eye_fill,
                _gray,
                'Preview scheduled notifications',
                () => Navigator.of(context).push(PushRoute(const NotificationsPreviewScreen())),
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: GroupHeader('Privacy & Security')),
        SliverToBoxAdapter(
          child: InsetGroup(
            dividerIndent: indent,
            children: [
              sw(CupertinoIcons.lock_fill, _graphite, 'App Lock (PIN)', s.appLock, (v) async {
                if (v) {
                  final ok = await Navigator.of(context).push<bool>(SlideUpRoute(const PinSetupScreen()));
                  if (ok == true) ctl.update((x) => x.copyWith(appLock: true));
                } else {
                  await ref.read(appLockProvider).clearPin();
                  ctl.update((x) => x.copyWith(appLock: false, biometrics: false));
                }
              }),
              if (!kIsWeb)
                sw(
                  CupertinoIcons.person_crop_circle_badge_checkmark,
                  _green,
                  'Face ID / Fingerprint',
                  s.biometrics,
                  s.appLock
                      ? (v) async {
                          if (v && !await ref.read(appLockProvider).biometricsAvailable()) {
                            if (context.mounted) toast(context, 'No fingerprint or face unlock set up on this phone');
                            return;
                          }
                          ctl.update((x) => x.copyWith(biometrics: v));
                        }
                      : null,
                ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: GroupHeader('Your Data')),
        SliverToBoxAdapter(
          child: InsetGroup(
            dividerIndent: indent,
            footer: 'Everything is stored on this phone. Backups are plain JSON files you can keep anywhere.',
            children: [
              nav(CupertinoIcons.table, _green, 'Export CSV', () async {
                final csv = await ref.read(ledgerProvider).exportCsv();
                await shareFile('kharchakro-$today.csv', 'text/csv', csv);
              }),
              nav(CupertinoIcons.cloud_upload_fill, _blue, 'Back up (JSON)', () async {
                final json = await ref.read(ledgerProvider).exportJson();
                await shareFile('kharchakro-backup-$today.json', 'application/json', json);
              }),
              nav(CupertinoIcons.arrow_counterclockwise, _teal, 'Restore from backup', () async {
                final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
                if (files.isEmpty) return;
                try {
                  final bytes = await files.first.xFile.readAsBytes();
                  if (!context.mounted) return;
                  final ok = await appleConfirm(
                    context,
                    title: 'Replace All Data?',
                    message: 'Everything currently in the app will be replaced by the backup.',
                    confirm: 'Replace',
                    destructive: true,
                  );
                  if (!ok) return;
                  final (pc, ec) = await ref.read(ledgerProvider).importJson(utf8.decode(bytes));
                  if (context.mounted) toast(context, 'Restored $pc people and $ec entries');
                } on FormatException catch (e) {
                  if (context.mounted) toast(context, e.message);
                }
              }),
              nav(CupertinoIcons.sparkles, _indigo, 'Try with sample data', () async {
                final ok = await appleConfirm(
                  context,
                  title: 'Load Sample Data?',
                  message: 'Adds 5 fictional people and a few months of example entries so you can explore.',
                  confirm: 'Continue',
                );
                if (!ok) return;
                final (people, entries) = buildSampleData(DateTime.now(), s.currency);
                final repo = ref.read(ledgerProvider);
                for (final x in people) {
                  await repo.savePerson(x);
                }
                await repo.saveEntries(entries);
                if (context.mounted) toast(context, 'Sample data added');
              }),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
        SliverToBoxAdapter(
          child: InsetGroup(
            children: [
              GroupRow(
                title: 'Sign Out',
                titleStyle: T.body(p.text),
                chevron: false,
                onTap: () async {
                  if (await appleConfirm(context, title: 'Sign Out?', message: 'Your data stays on this phone.', confirm: 'Sign Out')) {
                    ref.read(authProvider.notifier).signOut();
                  }
                },
              ),
              GroupRow(title: 'Delete Account', destructive: true, chevron: false, onTap: () => _deleteAccount(context, ref)),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
            child: Text('Kharcha Kro 1.0\nSounds are original (CC0). Font: Inter (SIL OFL).', textAlign: TextAlign.center, style: T.footnote(p.faint)),
          ),
        ),
      ],
    );
  }

  static Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final pass = TextEditingController();
    String? error;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (d) => StatefulBuilder(
        builder: (d, setState) {
          final p = d.pal;
          return Padding(
            padding: EdgeInsets.fromLTRB(0, 0, 0, MediaQuery.viewInsetsOf(d).bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.exclamationmark_triangle_fill, color: p.red, size: 40),
                const SizedBox(height: 12),
                Text('Delete Account', style: T.title2(p.text)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 8, 32, 18),
                  child: Text(
                    'This removes your account and every entry on this phone. It cannot be undone.',
                    textAlign: TextAlign.center,
                    style: T.subhead(p.muted),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: pass,
                    obscureText: true,
                    autofocus: true,
                    decoration: InputDecoration(hintText: 'Password', errorText: error),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppleButton(
                    label: 'Delete Account',
                    kind: ButtonKind.destructive,
                    onTap: () async {
                      try {
                        await ref.read(authProvider.notifier).deleteAccount(pass.text);
                        if (d.mounted) Navigator.pop(d);
                      } catch (e) {
                        setState(() => error = '$e');
                      }
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen(this.state, {super.key, this.embedded = false});
  final AppState state;
  final bool embedded;

  Future<void> _editField(
      BuildContext context, String title, String hint, String key) async {
    final v = await showInputDialog(context, title: title, hints: [hint]);
    if (v == null || v.isEmpty) return;
    await state.setSetting(key, v.first);
  }

  Future<void> _backup(BuildContext context) async {
    final data = await state.db.exportAll();
    // Prefer app-specific external storage (visible in Files under
    // Android/data/<package>/files) over private internal storage,
    // so the user can actually find and copy the backup file.
    final dir = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final file = File(p.join(dir.path, 'sayyaf_backup_$stamp.json'));
    // Atomic write: temp file then rename (spec §5.8).
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(data));
    await tmp.rename(file.path);
    if (context.mounted) {
      showSnack(context, 'Backup saved: ${file.path}');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final v = await showInputDialog(context,
        title: 'Restore backup',
        hints: ['Full path to backup .json file']);
    if (v == null || v.first.isEmpty || !context.mounted) return;
    final ok = await showConfirmDialog(context, 'Overwrite all data?',
        'Restoring replaces current data with the backup at:\n${v.first}\nThis cannot be undone.');
    if (!ok) return;
    try {
      final f = File(v.first);
      final decoded = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      await state.db.importAll(decoded);
      await state.load();
      if (context.mounted) showSnack(context, 'Backup restored.');
    } catch (e) {
      if (context.mounted) showSnack(context, 'Restore failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = ListenableBuilder(
      listenable: state,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SectionTitle('Profile'),
          ListTile(
            title: Text(state.userName.isEmpty ? 'Your name' : state.userName),
            subtitle: const Text('Shown in the greeting'),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editField(context, 'Your name', 'Name', 'userName'),
          ),
          const SectionTitle('Appearance & language'),
          ListTile(
            title: const Text('Theme'),
            subtitle: Text(state.themeMode),
            trailing: const Icon(Icons.brightness_6_outlined),
            onTap: () async {
              final modes = ['system', 'light', 'dark'];
              final next =
                  modes[(modes.indexOf(state.themeMode) + 1) % modes.length];
              await state.setSetting('themeMode', next);
            },
          ),
          ListTile(
            title: const Text('Currency'),
            subtitle: Text(state.currency),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () =>
                _editField(context, 'Currency code', 'e.g. LKR', 'currency'),
          ),
          const SectionTitle('Privacy & network'),
          SwitchListTile(
            title: const Text('Online mode'),
            subtitle: const Text(
                'OFF by default. SAYYAF OS never syncs, tracks or calls remote AI automatically.'),
            value: state.onlineMode,
            onChanged: (v) async {
              if (v &&
                  !await showConfirmDialog(context, 'Enable online mode?',
                      'Core features stay offline. Online features (later phases) still ask before sending anything.')) {
                return;
              }
              await state.setSetting('onlineMode', v ? '1' : '0');
            },
          ),
          const SectionTitle('Prayer location'),
          ListTile(
            title: Text('Latitude ${state.lat} · Longitude ${state.lng}'),
            subtitle: const Text('Default: Colombo, Sri Lanka (UTC+5:30)'),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              final v = await showInputDialog(context,
                  title: 'Location',
                  hints: ['Latitude', 'Longitude']);
              if (v == null) return;
              final la = double.tryParse(v[0]);
              final lo = double.tryParse(v[1]);
              if (la == null || lo == null) {
                if (context.mounted) {
                  showSnack(context, 'Enter valid numbers.');
                }
                return;
              }
              await state.setSetting('lat', '$la');
              await state.setSetting('lng', '$lo');
            },
          ),
          ListTile(
            title: const Text('Asr method'),
            subtitle: Text(state.asrFactor == 2
                ? 'Hanafi (factor 2)'
                : 'Standard/Shafiʿi (factor 1)'),
            trailing: const Icon(Icons.swap_horiz),
            onTap: () => state
                .setSetting('asrFactor', state.asrFactor == 2 ? '1' : '2'),
          ),
          const SectionTitle('Backup & restore (local)'),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Create backup (JSON)'),
            subtitle: const Text('Atomic local export of the full database'),
            onTap: () => _backup(context),
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined),
            title: const Text('Restore from backup file'),
            subtitle: const Text('Requires confirmation — overwrites current data'),
            onTap: () => _restore(context),
          ),
          const SectionTitle('About'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'SAYYAF OS — Your Personal Life Operating System\n'
              'Made by Sayyaf\n\n'
              'Version 1.1.0 (streamlined). Fully offline-first: no accounts, no telemetry, no cloud sync.\n\n'
              'Includes: Home, Tasks & Habits, Study, Money + 365-day challenge, Deen (calculated prayer times, Hijri, Dhikr), Notes, Journal, Focus timer, AI rule assistant + model registry, universal search, backup/restore.\n\n'
              'Removed in v1.1 (clutter/duplicates): Creator OS, Skill OS, File OS, Wellness, Insights tab — their numbers/features were folded into Home, Study and Focus.\n\n'
              'Later phases: native llama.cpp/MLC inference, Quran text/audio packs, Adhan notifications, document picker + PDF indexing, biometric journal lock, Drift migration with FTS5.',
            ),
          ),
        ],
      ),
    );
    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: body,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class JournalScreen extends StatelessWidget {
  const JournalScreen(this.state, {super.key});
  final AppState state;

  Future<void> _add(BuildContext context) async {
    final v = await showInputDialog(context, title: 'New journal entry',
        hints: [
          'Title',
          'Body (only stored on this device)',
          'Mood (e.g. grateful, calm)',
          'Tags (optional)',
        ]);
    if (v == null || v.first.isEmpty) return;
    await state.db.db.insert('journal_entries', {
      'id': newId(),
      'title': v[0],
      'body': v[1],
      'mood': v[2],
      'tags': v[3],
      'date': dayIso(DateTime.now()),
      'created_at': nowIso(),
    });
    await state.load();
  }

  Future<void> _edit(BuildContext context, Map<String, Object?> entry) async {
    final fields = ['title', 'body', 'mood', 'tags'];
    final hints = ['Title', 'Body', 'Mood', 'Tags'];
    final ctls = fields
        .map((f) => TextEditingController(text: '${entry[f] ?? ''}'))
        .toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit entry'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < hints.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                      controller: ctls[i],
                      decoration: InputDecoration(hintText: hints[i]),
                      maxLines: i == 1 ? 4 : 1),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    final values = ctls.map((c) => c.text.trim()).toList();
    for (final c in ctls) {
      c.dispose();
    }
    if (ok != true || values.first.isEmpty) return;
    await state.db.db.update(
        'journal_entries',
        {
          'title': values[0],
          'body': values[1],
          'mood': values[2],
          'tags': values[3]
        },
        where: 'id = ?',
        whereArgs: [entry['id']]);
    await state.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Journal OS')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _add(context),
          child: const Icon(Icons.add),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                  'Private by design: entries stay in the local database and are never sent to any AI/cloud service. Optional app-lock/encryption is a later phase — see Settings → About.'),
            ),
            if (state.journal.isEmpty)
              const EmptyState('No journal entries yet. Tap + to write.')
            else
              for (final j in state.journal)
                Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    title: Text('${j['title']}'),
                    subtitle: Text(
                        '${j['date']}${(j['mood'] as String?)?.isNotEmpty == true ? ' · ${j['mood']}' : ''}\n${j['body'] ?? ''}'),
                    onTap: () => _edit(context, j),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await showConfirmDialog(context,
                            'Delete entry?', 'Delete "${j['title']}"?');
                        if (!ok) return;
                        await state.db.db.delete('journal_entries',
                            where: 'id = ?', whereArgs: [j['id']]);
                        await state.load();
                      },
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

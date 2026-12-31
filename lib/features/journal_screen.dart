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
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

const kCreatorStages = [
  'IDEA', 'RESEARCH', 'SCRIPT', 'VOICEOVER', 'ASSETS',
  'EDITING', 'THUMBNAIL', 'QUALITY CHECK', 'SCHEDULED', 'PUBLISHED',
];

class CreatorScreen extends StatelessWidget {
  const CreatorScreen(this.state, {super.key});
  final AppState state;

  Future<void> _add(BuildContext context) async {
    final v = await showInputDialog(context, title: 'New creator project',
        hints: [
          'Video / project title',
          'Notes (optional)',
          'Deadline YYYY-MM-DD (optional)',
        ]);
    if (v == null || v.first.isEmpty) return;
    await state.db.db.insert('creator_projects', {
      'id': newId(),
      'title': v[0],
      'status': 'IDEA',
      'priority': 1,
      'deadline': v[2].isEmpty ? null : v[2],
      'notes': v[1],
      'created_at': nowIso(),
    });
    await state.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Creator OS')),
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
                  'Pipeline: IDEA → RESEARCH → SCRIPT → VOICEOVER → ASSETS → EDITING → THUMBNAIL → QUALITY CHECK → SCHEDULED → PUBLISHED. Use “Advance” to move a project one stage.'),
            ),
            if (state.creatorProjects.isEmpty)
              const EmptyState(
                  'No creator projects yet. Tap + to add an idea.')
            else
              for (final p in state.creatorProjects)
                Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    title: Text('${p['title']}'),
                    subtitle: Text(
                        'Stage: ${p['status']}${p['deadline'] != null ? ' · due ${p['deadline']}' : ''}\n${p['notes'] ?? ''}'),
                    trailing: (p['status'] == 'PUBLISHED')
                        ? const Chip(label: Text('Published'))
                        : FilledButton.tonal(
                            onPressed: () async {
                              final idx = kCreatorStages
                                  .indexOf(p['status'] as String);
                              final next = kCreatorStages[
                                  (idx + 1).clamp(0, kCreatorStages.length - 1)];
                              await state.db.db.update(
                                  'creator_projects', {'status': next},
                                  where: 'id = ?', whereArgs: [p['id']]);
                              await state.load();
                            },
                            child: const Text('Advance'),
                          ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

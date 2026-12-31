import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

/// Study OS (also used for Skill OS roadmaps: create a "subject" named
/// e.g. "Programming — Dart" and track its topics the same way).
class StudyScreen extends StatelessWidget {
  const StudyScreen(this.state, {super.key, this.title = 'Study OS'});
  final AppState state;
  final String title;

  Future<void> _addSubject(BuildContext context) async {
    final v = await showInputDialog(context,
        title: 'New subject / skill',
        hints: ['Name', 'Exam date YYYY-MM-DD (optional)']);
    if (v == null || v.first.isEmpty) return;
    await state.db.db.insert('subjects', {
      'id': newId(),
      'name': v[0],
      'exam_date': v[1].isEmpty ? null : v[1],
    });
    await state.load();
  }

  Future<void> _addTopic(BuildContext context, String subjectId) async {
    final v = await showInputDialog(context,
        title: 'New topic', hints: ['Topic title']);
    if (v == null || v.first.isEmpty) return;
    await state.db.db.insert('study_topics', {
      'id': newId(),
      'subject_id': subjectId,
      'title': v.first,
      'done': 0,
      'confidence': 0,
      'updated_at': nowIso(),
    });
    await state.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Add subject',
              onPressed: () => _addSubject(context),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Overall: ${state.studyPercent.toStringAsFixed(0)}% topics complete '
                '(${state.topics.where((t) => t['done'] == 1).length}/${state.topics.length}). '
                'Tap a topic\'s checkbox to complete it; confidence 0–3 gauges mastery.',
              ),
            ),
            for (final s in state.subjects) ...[
              SectionTitle('${s['name']}'
                  '${s['exam_date'] != null ? ' · exam ${s['exam_date']}' : ''}'),
              for (final t in state.topics.where((t) => t['subject_id'] == s['id']))
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: Checkbox(
                      value: t['done'] == 1,
                      onChanged: (done) async {
                        await state.db.db.update(
                            'study_topics',
                            {'done': done! ? 1 : 0, 'updated_at': nowIso()},
                            where: 'id = ?',
                            whereArgs: [t['id']]);
                        await state.load();
                      },
                    ),
                    title: Text('${t['title']}'),
                    subtitle: Text('Confidence: ${t['confidence']}/3'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.trending_up, size: 20),
                          tooltip: 'Raise confidence',
                          onPressed: () async {
                            final next =
                                (((t['confidence'] as num).toInt()) + 1) % 4;
                            await state.db.db.update(
                                'study_topics', {'confidence': next},
                                where: 'id = ?', whereArgs: [t['id']]);
                            await state.load();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await state.db.db.delete('study_topics',
                                where: 'id = ?', whereArgs: [t['id']]);
                            await state.load();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: () => _addTopic(context, s['id'] as String),
                icon: const Icon(Icons.add),
                label: Text('Add topic to ${s['name']}'),
              ),
            ],
            if (state.subjects.isEmpty)
              const EmptyState('No subjects yet. Tap + to add one.'),
          ],
        ),
      ),
    );
  }
}

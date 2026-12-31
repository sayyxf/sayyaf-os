import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class LifeScreen extends StatelessWidget {
  const LifeScreen(this.state, {super.key});
  final AppState state;

  Future<void> _addTask(BuildContext context) async {
    final v = await showInputDialog(context, title: 'New task', hints: [
      'Title',
      'Notes (optional)',
      'Due date YYYY-MM-DD (optional)',
      'Priority 0 low – 3 urgent (optional)',
    ]);
    if (v == null || v.first.isEmpty) return;
    await state.db.db.insert('tasks', {
      'id': newId(),
      'title': v[0],
      'notes': v[1],
      'due_date': v[2].isEmpty ? null : v[2],
      'priority': int.tryParse(v[3]) ?? 1,
      'done': 0,
      'recurrence': '',
      'created_at': nowIso(),
    });
    await state.load();
  }

  Future<void> _addHabit(BuildContext context) async {
    final v = await showInputDialog(context, title: 'New habit', hints: [
      'Habit name',
      'Times per week (default 7)',
    ]);
    if (v == null || v.first.isEmpty) return;
    await state.db.db.insert('habits', {
      'id': newId(),
      'name': v[0],
      'target_per_week': int.tryParse(v[1]) ?? 7,
    });
    await state.load();
  }

  int _streak(String habitId) {
    final days = state.habitLogs
        .where((l) => l['habit_id'] == habitId)
        .map((l) => l['date'] as String)
        .toSet();
    var streak = 0;
    var day = DateTime.now();
    // Allow today to be pending: start checking from today, step back.
    while (days.contains(dayIso(day))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Life OS — Tasks & Habits')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _addTask(context),
          child: const Icon(Icons.add),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            const SectionTitle('Tasks'),
            if (state.tasks.isEmpty)
              const EmptyState('No tasks yet. Tap + to add your first task.')
            else
              for (final t in state.tasks)
                Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: Checkbox(
                      value: t['done'] == 1,
                      onChanged: (done) async {
                        await state.db.db.update(
                            'tasks', {'done': done! ? 1 : 0},
                            where: 'id = ?', whereArgs: [t['id']]);
                        await state.load();
                      },
                    ),
                    title: Text('${t['title']}',
                        style: TextStyle(
                            decoration: t['done'] == 1
                                ? TextDecoration.lineThrough
                                : null)),
                    subtitle: Text(
                        '${t['due_date'] ?? 'No due date'} · Priority ${t['priority']}${(t['notes'] as String?)?.isNotEmpty == true ? '\n${t['notes']}' : ''}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!context.mounted) return;
                        final ok = await showConfirmDialog(context, 'Delete task?',
                            'Delete "${t['title']}"? This cannot be undone.');
                        if (!ok) return;
                        await state.db.db.delete('tasks',
                            where: 'id = ?', whereArgs: [t['id']]);
                        await state.load();
                      },
                    ),
                  ),
                ),
            const SectionTitle('Habits'),
            Row(
              children: [
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _addHabit(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add habit'),
                ),
                const SizedBox(width: 16),
              ],
            ),
            if (state.habits.isEmpty)
              const EmptyState('No habits yet.')
            else
              for (final h in state.habits)
                Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  child: ListTile(
                    title: Text('${h['name']}'),
                    subtitle: Text(
                        'Streak: ${_streak(h['id'] as String)} day(s) · Target ${h['target_per_week']}×/week'),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        await state.db.db.insert(
                          'habit_logs',
                          {'habit_id': h['id'], 'date': dayIso(DateTime.now())},
                          conflictAlgorithm: ConflictAlgorithm.ignore,
                        );
                        await state.load();
                        if (context.mounted) {
                          showSnack(context, 'Marked done today.');
                        }
                      },
                      child: const Text('Done today'),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

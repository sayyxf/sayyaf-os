import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class LifeScreen extends StatelessWidget {
  const LifeScreen(this.state, {super.key});
  final AppState state;

  Future<void> _taskDialog(BuildContext context,
      [Map<String, Object?>? existing]) async {
    final isEdit = existing != null;
    final titleCtl =
        TextEditingController(text: '${existing?['title'] ?? ''}');
    final notesCtl =
        TextEditingController(text: '${existing?['notes'] ?? ''}');
    DateTime? due = (existing?['due_date'] as String?)?.isEmpty ?? true
        ? null
        : DateTime.tryParse('${existing!['due_date']}');
    var priority = (existing?['priority'] as num?)?.toInt() ?? 1;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(isEdit ? 'Edit task' : 'New task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: titleCtl,
                    decoration: const InputDecoration(hintText: 'Title')),
                const SizedBox(height: 12),
                TextField(
                    controller: notesCtl,
                    decoration: const InputDecoration(hintText: 'Notes (optional)'),
                    maxLines: 2),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(due == null
                      ? 'No due date'
                      : 'Due ${DateFormat('d MMM yyyy').format(due!)}'),
                  trailing: Wrap(spacing: 4, children: [
                    if (due != null)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setLocal(() => due = null),
                      ),
                    IconButton(
                      icon: const Icon(Icons.edit_calendar_outlined),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: due ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setLocal(() => due = picked);
                      },
                    ),
                  ]),
                ),
                Row(
                  children: [
                    const Text('Priority: '),
                    for (var p = 0; p <= 3; p++)
                      ChoiceChip(
                        label: Text(p == 0
                            ? 'Low'
                            : p == 3
                                ? 'Urgent'
                                : '$p'),
                        selected: priority == p,
                        onSelected: (_) => setLocal(() => priority = p),
                      ),
                  ],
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
                child: Text(isEdit ? 'Save changes' : 'Add task')),
          ],
        ),
      ),
    );
    final title = titleCtl.text.trim();
    final notes = notesCtl.text.trim();
    final dueDate = due == null ? null : dayIso(due!);
    final prio = priority;
    titleCtl.dispose();
    notesCtl.dispose();
    if (result != true || title.isEmpty) return;
    if (isEdit) {
      await state.db.db.update(
          'tasks',
          {
            'title': title,
            'notes': notes,
            'due_date': dueDate,
            'priority': prio
          },
          where: 'id = ?',
          whereArgs: [existing['id']]);
    } else {
      await state.db.db.insert('tasks', {
        'id': newId(),
        'title': title,
        'notes': notes,
        'due_date': dueDate,
        'priority': prio,
        'done': 0,
        'recurrence': '',
        'created_at': nowIso(),
      });
    }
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
        appBar: AppBar(title: const Text('Tasks & Habits')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _taskDialog(context),
          child: const Icon(Icons.add),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            const SectionTitle('Tasks — tap a task to edit'),
            if (state.tasks.isEmpty)
              const EmptyState('No tasks yet. Tap + to add your first task.')
            else
              for (final t in state.tasks)
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                    onTap: () => _taskDialog(context, t),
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
                Builder(builder: (context) {
                  final doneToday = state.habitLogs.any((l) =>
                      l['habit_id'] == h['id'] &&
                      l['date'] == dayIso(DateTime.now()));
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      title: Text('${h['name']}'),
                      subtitle: Text(
                          'Streak: ${_streak(h['id'] as String)} day(s) · Target ${h['target_per_week']}×/week'),
                      trailing: FilledButton.tonal(
                        onPressed: () async {
                          if (doneToday) {
                            await state.db.db.delete('habit_logs',
                                where: 'habit_id = ? AND date = ?',
                                whereArgs: [
                                  h['id'],
                                  dayIso(DateTime.now())
                                ]);
                          } else {
                            await state.db.db.insert(
                              'habit_logs',
                              {
                                'habit_id': h['id'],
                                'date': dayIso(DateTime.now())
                              },
                              conflictAlgorithm: ConflictAlgorithm.ignore,
                            );
                          }
                          await state.load();
                        },
                        child: Text(doneToday ? 'Done ✓ Undo' : 'Done today'),
                      ),
                    ),
                  );
                }),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sayyaf_os/core/design_tokens.dart';
import 'package:sayyaf_os/core/prayer_times.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen(this.state, {super.key, required this.onOpenModule});
  final AppState state;
  final void Function(String moduleId) onOpenModule;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final now = DateTime.now();
        final name = state.userName.isEmpty ? 'there' : state.userName;
        final prayers = calculatePrayerTimes(
            date: now,
            latitude: state.lat,
            longitude: state.lng,
            asrFactor: state.asrFactor);
        final (nextName, nextTime) = prayers.nextAfter(now);
        final due = state.tasksDueToday;
        final isEmpty = state.tasks.isEmpty &&
            state.topics.isEmpty &&
            state.transactions.isEmpty;

        Widget stat(String label, String value, IconData icon, Color color) =>
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.s3),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTokens.s2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius:
                            BorderRadius.circular(AppTokens.rSmall),
                      ),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    const SizedBox(width: AppTokens.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );

        return ListView(
          padding: const EdgeInsets.only(bottom: AppTokens.s6),
          children: [
            // Colourful greeting header
            Container(
              margin: const EdgeInsets.all(AppTokens.s4),
              padding: const EdgeInsets.all(AppTokens.s5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E7C66), Color(0xFF2D9CDB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppTokens.rXl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('As-salāmu ʿalaykum, $name',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: AppTokens.s1),
                  Text(
                    '${DateFormat('EEEE, d MMMM').format(now)} · ${DateFormat('HH:mm').format(now)}${state.onlineMode ? '' : ' · 🔒 Offline'}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: AppTokens.s3),
                  Text(
                    'Next prayer: $nextName · ${DateFormat('HH:mm').format(nextTime)}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (isEmpty)
              Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: AppTokens.s4, vertical: AppTokens.s2),
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: const Padding(
                  padding: EdgeInsets.all(AppTokens.s4),
                  child: Text(
                      '👋 Welcome! Start simple:\n1) Tap + to add your first task\n2) Open Study and add a topic\n3) Create your 365-day savings plan in Money\nEverything stays on this device.'),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTokens.s4, AppTokens.s2,
                  AppTokens.s4, AppTokens.s2),
              child: Text('Today',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
              childAspectRatio: 2.4,
              mainAxisSpacing: AppTokens.s3,
              crossAxisSpacing: AppTokens.s3,
              children: [
                stat('Due today', '${due.length}', Icons.today_rounded,
                    const Color(0xFF7C5CFF)),
                stat('Open tasks', '${state.openTasks}', Icons.task_alt_rounded,
                    const Color(0xFF2D9CDB)),
                stat(
                    'Study done',
                    '${state.topics.where((t) => t['done'] == 1).length}/${state.topics.length}',
                    Icons.school_rounded,
                    const Color(0xFFF2994A)),
                stat('Focus today', '${state.focusMinutesToday} min',
                    Icons.timer_rounded, const Color(0xFF56CCF2)),
                stat(
                    'Savings',
                    'LKR ${state.savingsSavedAmount}',
                    Icons.savings_rounded,
                    const Color(0xFF27AE60)),
                stat(
                    'Next prayer',
                    '$nextName ${DateFormat('HH:mm').format(nextTime)}',
                    Icons.mosque_rounded,
                    const Color(0xFFC9A227)),
              ],
            ),
            const SectionTitle("Today's priorities"),
            if (due.isEmpty)
              const EmptyState(
                  'Nothing due today 🎉\nTap + below to add a task.')
            else
              for (final t in due)
                Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: AppTokens.s4, vertical: AppTokens.s1),
                  child: ListTile(
                    leading: Checkbox(
                      value: false,
                      onChanged: (_) async {
                        await state.db.db.update(
                            'tasks', {'done': 1},
                            where: 'id = ?', whereArgs: [t['id']]);
                        await state.load();
                      },
                    ),
                    title: Text('${t['title']}'),
                    subtitle: Text('${t['notes'] ?? ''}'),
                  ),
                ),
            const SectionTitle('Quick actions'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
              child: Wrap(
                spacing: AppTokens.s2,
                runSpacing: AppTokens.s2,
                children: [
                  ActionChip(
                      avatar: const Icon(Icons.add_task, size: 18),
                      label: const Text('Add task'),
                      onPressed: () => _quickAdd(context, isTask: true)),
                  ActionChip(
                      avatar: const Icon(Icons.note_add_outlined, size: 18),
                      label: const Text('Add note'),
                      onPressed: () => _quickAdd(context, isTask: false)),
                  ActionChip(
                      avatar: const Icon(Icons.timer_outlined, size: 18),
                      label: const Text('Focus 25 min'),
                      onPressed: () => onOpenModule('focus')),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _quickAdd(BuildContext context, {required bool isTask}) async {
    final values = await showInputDialog(context,
        title: isTask ? 'Quick task' : 'Quick note',
        hints: isTask
            ? ['Task title', 'Notes (optional)']
            : ['Note title', 'Body (optional)']);
    if (values == null || values.first.isEmpty || !context.mounted) return;
    if (isTask) {
      await state.db.db.insert('tasks', {
        'id': newId(),
        'title': values[0],
        'notes': values[1],
        'due_date': dayIso(DateTime.now()),
        'priority': 1,
        'done': 0,
        'recurrence': '',
        'created_at': nowIso(),
      });
    } else {
      await state.db.db.insert('notes', {
        'id': newId(),
        'title': values[0],
        'body': values[1],
        'tags': '',
        'favorite': 0,
        'created_at': nowIso(),
        'updated_at': nowIso(),
      });
    }
    await state.load();
    if (context.mounted) showSnack(context, 'Saved.');
  }
}

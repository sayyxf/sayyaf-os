import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sayyaf_os/core/design_tokens.dart';
import 'package:sayyaf_os/core/prayer_times.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final now = DateTime.now();
        final name = state.userName.isEmpty ? 'there' : state.userName;
        final prayers = calculatePrayerTimes(
            date: now, latitude: state.lat, longitude: state.lng,
            asrFactor: state.asrFactor);
        final (nextName, nextTime) = prayers.nextAfter(now);
        final due = state.tasksDueToday;
        final studyPct = state.studyPercent;
        final saved = state.savingsSavedAmount;
        final target = state.savingsTarget;

        Widget statCard(String label, String value, IconData icon) => Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: AppTokens.s2),
                    Text(value,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(label,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            );

        return ListView(
          padding: const EdgeInsets.only(bottom: AppTokens.s6),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppTokens.s4, AppTokens.s5, AppTokens.s4, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('As-salāmu ʿalaykum, $name',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: AppTokens.s1),
                  Text(
                      '${DateFormat('EEEE, d MMMM yyyy').format(now)} · ${DateFormat('HH:mm').format(now)}'
                      '${state.onlineMode ? '' : ' · Offline'}'),
                ],
              ),
            ),
            const SectionTitle('Today at a glance'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
              childAspectRatio: 2.1,
              mainAxisSpacing: AppTokens.s3,
              crossAxisSpacing: AppTokens.s3,
              children: [
                statCard('Open tasks', '${state.openTasks}', Icons.task_alt),
                statCard('Due today', '${due.length}', Icons.today),
                statCard('Study topics done',
                    '${state.topics.where((t) => t['done'] == 1).length}/${state.topics.length} (${studyPct.toStringAsFixed(0)}%)',
                    Icons.school),
                statCard('Focus today', '${state.focusMinutesToday} min',
                    Icons.timer),
                statCard('365-day savings',
                    'LKR $saved${target > 0 ? ' / $target' : ''}',
                    Icons.savings),
                statCard('Next prayer',
                    '$nextName ${DateFormat('HH:mm').format(nextTime)}',
                    Icons.mosque),
              ],
            ),
            const SectionTitle("Today's priorities"),
            if (due.isEmpty)
              const EmptyState(
                  'No tasks due today. Add one from Life OS or Quick Capture (+).')
            else
              for (final t in due)
                Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: AppTokens.s4, vertical: AppTokens.s1),
                  child: ListTile(
                    leading: const Icon(Icons.flag_outlined),
                    title: Text('${t['title']}'),
                    subtitle: Text('${t['notes'] ?? ''}'),
                  ),
                ),
            const SectionTitle('Daily summary'),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.s4),
                child: Text(
                  state.loaded
                      ? '• ${state.openTasks} open task(s)\n'
                          '• Study: ${studyPct.toStringAsFixed(0)}% complete across ${state.topics.length} topic(s)\n'
                          '• Focus today: ${state.focusMinutesToday} minute(s)\n'
                          '• Savings saved: LKR $saved${target > 0 ? ' of LKR $target' : ' (plan not created yet)'}\n'
                          '• Next prayer: $nextName at ${DateFormat('HH:mm').format(nextTime)} (calculated — may differ from your mosque)'
                      : 'Loading…',
                ),
              ),
            ),
            const SectionTitle('Quick actions'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.s4),
              child: Wrap(
                spacing: AppTokens.s2,
                children: [
                  ActionChip(
                      avatar: const Icon(Icons.add_task, size: 18),
                      label: const Text('Add task'),
                      onPressed: () => _quickAdd(context, isTask: true)),
                  ActionChip(
                      avatar: const Icon(Icons.note_add_outlined, size: 18),
                      label: const Text('Add note'),
                      onPressed: () => _quickAdd(context, isTask: false)),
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
    if (context.mounted) showSnack(context, 'Saved locally.');
  }
}

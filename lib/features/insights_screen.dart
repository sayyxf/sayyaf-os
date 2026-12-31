import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

/// Insights: only statistics computed from stored records (spec §5.7).
/// When there is no data, it says so instead of showing zeros as insight.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final now = DateTime.now();
        final last7 = List.generate(
            7, (i) => now.subtract(Duration(days: 6 - i)).toIso8601String().substring(0, 10));
        int focusInWeek = 0;
        for (final f in state.focusSessions) {
          if (last7.contains(f['date'])) {
            focusInWeek += (f['minutes'] as num).toInt();
          }
        }
        final income = state.transactions
            .where((t) => t['is_income'] == 1)
            .fold<double>(0, (s, t) => s + (t['amount'] as num).toDouble());
        final expense = state.transactions
            .where((t) => t['is_income'] != 1)
            .fold<double>(0, (s, t) => s + (t['amount'] as num).toDouble());
        final habitDoneDates = state.habitLogs
            .map((h) => h['date'] as String)
            .toSet()
            .length;
        final prayersThisWeek = last7.where((d) => state.prayerLogs
            .any((p) => p['date'] == d)).length;

        Widget row(String label, String value, String note) => Card(
              margin:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                title: Text(label),
                subtitle: Text(note),
                trailing: Text(value,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            );

        return Scaffold(
          appBar: AppBar(title: const Text('Insights')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const SectionTitle('Last 7 days (from your records)'),
              row('Focus', '$focusInWeek min',
                  '${state.focusSessions.length} session(s) on record'),
              row('Study', '${state.studyPercent.toStringAsFixed(0)}%',
                  '${state.topics.where((t) => t['done'] == 1).length} of ${state.topics.length} topics complete'),
              row('Prayer tracking', '$prayersThisWeek/7 days',
                  'Days with at least one prayer marked this week (${state.prayerLogs.length} marks total)'),
              row('Habits', '$habitDoneDates day-marks',
                  '${state.habits.length} habit(s) tracked'),
              const SectionTitle('Money (all records)'),
              row('Income recorded', '${income.toStringAsFixed(0)} ${state.currency}',
                  '${state.transactions.where((t) => t['is_income'] == 1).length} transaction(s)'),
              row('Expenses recorded', '${expense.toStringAsFixed(0)} ${state.currency}',
                  '${state.transactions.where((t) => t['is_income'] != 1).length} transaction(s)'),
              row('365-day savings',
                  '${state.savingsSavedAmount}/${state.savingsTarget}',
                  '${state.savingsDays.where((d) => d['saved'] == 1).length} day(s) marked saved by you'),
              if (state.tasks.isEmpty && state.topics.isEmpty)
                const EmptyState(
                    'Not enough data yet — Insights appear once you record tasks, study, focus or money. Nothing here is estimated.'),
            ],
          ),
        );
      },
    );
  }
}

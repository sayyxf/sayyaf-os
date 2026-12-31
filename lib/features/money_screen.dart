import 'package:flutter/material.dart';
import 'package:sayyaf_os/core/savings_algorithm.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class MoneyScreen extends StatelessWidget {
  const MoneyScreen(this.state, {super.key});
  final AppState state;

  Future<void> _addTx(BuildContext context) async {
    final v = await showInputDialog(context, title: 'New transaction', hints: [
      'Title',
      'Amount (${state.currency}, e.g. 500)',
      'Category (e.g. Food, Transport)',
      'Type: income or expense',
    ]);
    if (v == null || v.first.isEmpty) return;
    final amount = double.tryParse(v[1].replaceAll(',', ''));
    if (amount == null) {
      if (context.mounted) showSnack(context, 'Enter a valid amount.');
      return;
    }
    await state.db.db.insert('transactions', {
      'id': newId(),
      'title': v[0],
      'amount': amount,
      'is_income': v[3].toLowerCase().startsWith('in') ? 1 : 0,
      'category': v[2].isEmpty ? 'General' : v[2],
      'date': dayIso(DateTime.now()),
      'created_at': nowIso(),
    });
    await state.load();
  }

  Future<void> _createPlan(BuildContext context) async {
    final plan = generateSavingsPlan(); // 365 × LKR 50–500 = LKR 100,000
    final batch = state.db.db.batch();
    for (var i = 0; i < plan.length; i++) {
      batch.insert('savings_days',
          {'day_index': i + 1, 'amount': plan[i], 'saved': 0});
    }
    await batch.commit(noResult: true);
    await state.load();
    if (context.mounted) {
      showSnack(context, '365-day plan created: exactly LKR 100,000.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bal = state.savingsBalance;
    final savedCount =
        state.savingsDays.where((d) => d['saved'] == 1).length;
    final nextUnSaved = state.savingsDays
        .where((d) => d['saved'] == 0)
        .toList();
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Money OS')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _addTx(context),
          child: const Icon(Icons.add),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            SectionTitle('Balance (${state.currency})'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    '${bal >= 0 ? '+' : ''}${bal.toStringAsFixed(2)} ${state.currency}\n'
                    'Opening balance is 0 until you record income/expense below.',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
            ),
            const SectionTitle('365-Day Savings Challenge — LKR 100,000'),
            if (!state.savingsPlanCreated)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FilledButton(
                  onPressed: () => _createPlan(context),
                  child: const Text('Create 365-day plan (LKR 50–500/day)'),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Saved ${state.savingsSavedAmount} of ${state.savingsTarget} '
                  '· $savedCount/365 days done.\n'
                  'Money is NEVER marked saved automatically — tap a day only after you actually save it.',
                ),
              ),
              const SizedBox(height: 8),
              if (nextUnSaved.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final d in nextUnSaved.take(30))
                      ActionChip(
                        label: Text(
                            'Day ${d['day_index']}: LKR ${d['amount']}'),
                        onPressed: () async {
                          final ok = await showConfirmDialog(context,
                              'Mark day ${d['day_index']} saved?',
                              'Confirm you actually saved LKR ${d['amount']} today.');
                          if (!ok) return;
                          await state.db.db.update(
                              'savings_days',
                              {'saved': 1, 'saved_date': dayIso(DateTime.now())},
                              where: 'day_index = ?',
                              whereArgs: [d['day_index']]);
                          await state.load();
                        },
                      ),
                  ]),
                ),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'Showing the next 30 unsaved days. Adjusting individual amounts (rebalance) arrives with the full plan editor.'),
              ),
            ],
            const SectionTitle('Transactions'),
            if (state.transactions.isEmpty)
              const EmptyState('No transactions yet. Tap + to add one.')
            else
              for (final t in state.transactions)
                Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: Icon(
                        t['is_income'] == 1
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                        color: t['is_income'] == 1 ? Colors.green : Colors.red),
                    title: Text('${t['title']}'),
                    subtitle: Text('${t['date']} · ${t['category']}'),
                    trailing: Text(
                        '${t['is_income'] == 1 ? '+' : '-'}${state.currency} ${t['amount']}'),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

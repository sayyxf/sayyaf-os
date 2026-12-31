import 'package:flutter/material.dart';
import 'package:sayyaf_os/core/design_tokens.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/ai_screen.dart';
import 'package:sayyaf_os/features/home_screen.dart';
import 'package:sayyaf_os/features/insights_screen.dart';
import 'package:sayyaf_os/features/modules_screen.dart';
import 'package:sayyaf_os/features/search_screen.dart';
import 'package:sayyaf_os/features/settings_screen.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final state = AppState(db);
  await state.load();
  runApp(SayyafApp(state));
}

class SayyafApp extends StatelessWidget {
  const SayyafApp(this.state, {super.key});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final mode = switch (state.themeMode) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        return MaterialApp(
          title: 'SAYYAF OS',
          debugShowCheckedModeBanner: false,
          theme: AppTokens.theme(Brightness.light),
          darkTheme: AppTokens.theme(Brightness.dark),
          themeMode: mode,
          home: Shell(state),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  const Shell(this.state, {super.key});
  final AppState state;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  Future<void> _quickCapture() async {
    final kind = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Quick capture'),
        children: [
          for (final (id, label) in [
            ('task', 'Task'),
            ('note', 'Note'),
            ('journal', 'Journal entry'),
            ('expense', 'Expense'),
          ])
            SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, id),
                child: Text(label)),
        ],
      ),
    );
    if (kind == null || !mounted) return;
    final v = await showInputDialog(context,
        title: 'Quick $kind',
        hints: kind == 'expense'
            ? ['Title', 'Amount (LKR)']
            : ['Title', 'Details (optional)']);
    if (v == null || v.first.isEmpty) return;
    final db = widget.state.db.db;
    switch (kind) {
      case 'task':
        await db.insert('tasks', {
          'id': newId(),
          'title': v[0],
          'notes': v[1],
          'due_date': dayIso(DateTime.now()),
          'priority': 1,
          'done': 0,
          'recurrence': '',
          'created_at': nowIso(),
        });
      case 'note':
        await db.insert('notes', {
          'id': newId(),
          'title': v[0],
          'body': v[1],
          'tags': '',
          'favorite': 0,
          'created_at': nowIso(),
          'updated_at': nowIso(),
        });
      case 'journal':
        await db.insert('journal_entries', {
          'id': newId(),
          'title': v[0],
          'body': v[1],
          'mood': '',
          'tags': '',
          'date': dayIso(DateTime.now()),
          'created_at': nowIso(),
        });
      case 'expense':
        final amount = double.tryParse(v[1].replaceAll(',', ''));
        if (amount == null) {
          if (mounted) showSnack(context, 'Enter a valid amount.');
          return;
        }
        await db.insert('transactions', {
          'id': newId(),
          'title': v[0],
          'amount': amount,
          'is_income': 0,
          'category': 'General',
          'date': dayIso(DateTime.now()),
          'created_at': nowIso(),
        });
    }
    await widget.state.load();
    if (mounted) showSnack(context, 'Saved locally.');
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pages = [
      HomeScreen(state),
      ModulesScreen(state),
      AiScreen(state),
      InsightsScreen(state),
      SettingsScreen(state, embedded: true),
    ];
    final titles = ['SAYYAF OS', 'Modules', 'AI Assistant', 'Insights', 'Settings'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Universal search',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => SearchScreen(state))),
          ),
          IconButton(
            icon: Icon(state.onlineMode
                ? Icons.wifi
                : Icons.wifi_off_outlined),
            tooltip: state.onlineMode ? 'Online mode' : 'Offline mode',
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: FloatingActionButton(
        onPressed: _quickCapture,
        tooltip: 'Quick capture',
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.apps_outlined),
              selectedIcon: Icon(Icons.apps),
              label: 'Modules'),
          NavigationDestination(
              icon: Icon(Icons.smart_toy_outlined),
              selectedIcon: Icon(Icons.smart_toy),
              label: 'AI'),
          NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights),
              label: 'Insights'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings'),
        ],
      ),
    );
  }
}

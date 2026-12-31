import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen(this.state, {super.key});
  final AppState state;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<({String kind, String title, String subtitle})> _results = [];
  bool _searched = false;
  int _runToken = 0;

  Future<void> _run(String q) async {
    final token = ++_runToken;
    final r = await widget.state.search(q);
    // Ignore stale results from earlier keystrokes.
    if (!mounted || token != _runToken) return;
    setState(() {
      _results = r;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Universal Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search tasks, notes, topics, money, journal…',
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: _run,
              onChanged: _run,
            ),
          ),
          Expanded(
            child: !_searched
                ? const EmptyState('Type to search everything on this device.')
                : _results.isEmpty
                    ? const EmptyState('No matches found.')
                    : ListView(
                        children: [
                          for (final r in _results)
                            ListTile(
                              leading: Chip(label: Text(r.kind)),
                              title: Text(r.title),
                              subtitle: Text(r.subtitle),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen(this.state, {super.key});
  final AppState state;
  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  String _query = '';

  Future<void> _add() async {
    final v = await showInputDialog(context, title: 'New note', hints: [
      'Title',
      'Body',
      'Tags (comma separated, optional)',
    ]);
    if (v == null || v.first.isEmpty || !mounted) return;
    await widget.state.db.db.insert('notes', {
      'id': newId(),
      'title': v[0],
      'body': v[1],
      'tags': v[2],
      'favorite': 0,
      'created_at': nowIso(),
      'updated_at': nowIso(),
    });
    await widget.state.load();
  }

  Future<void> _edit(Map<String, Object?> note) async {
    final titleCtl = TextEditingController(text: '${note['title']}');
    final bodyCtl = TextEditingController(text: '${note['body'] ?? ''}');
    final tagsCtl = TextEditingController(text: '${note['tags'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit note'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: titleCtl,
                decoration: const InputDecoration(hintText: 'Title')),
            const SizedBox(height: 12),
            TextField(
                controller: bodyCtl,
                decoration: const InputDecoration(hintText: 'Body'),
                maxLines: 5),
            const SizedBox(height: 12),
            TextField(
                controller: tagsCtl,
                decoration: const InputDecoration(hintText: 'Tags')),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    final values = (titleCtl.text.trim(), bodyCtl.text, tagsCtl.text.trim());
    titleCtl.dispose();
    bodyCtl.dispose();
    tagsCtl.dispose();
    if (ok != true || values.$1.isEmpty) return;
    await widget.state.db.db.update(
        'notes',
        {
          'title': values.$1,
          'body': values.$2,
          'tags': values.$3,
          'updated_at': nowIso()
        },
        where: 'id = ?',
        whereArgs: [note['id']]);
    await widget.state.load();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final q = _query.toLowerCase();
        final notes = state.notes.where((n) {
          if (q.isEmpty) return true;
          return '${n['title']} ${n['body']} ${n['tags']}'
              .toLowerCase()
              .contains(q);
        }).toList();
        return Scaffold(
          appBar: AppBar(title: const Text('Knowledge OS')),
          floatingActionButton: FloatingActionButton(
            onPressed: _add,
            child: const Icon(Icons.add),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search notes & tags…',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: notes.isEmpty
                    ? const EmptyState(
                        'No notes match. Tap + to capture knowledge.')
                    : ListView(
                        children: [
                          for (final n in notes)
                            Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                              child: ListTile(
                                title: Text('${n['title']}'),
                                subtitle: Text(
                                    '${n['body'] ?? ''}${(n['tags'] as String?)?.isNotEmpty == true ? '\n🏷 ${n['tags']}' : ''}'),
                                onTap: () => _edit(n),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 20),
                                      onPressed: () async {
                                        await state.db.db.delete('notes',
                                            where: 'id = ?',
                                            whereArgs: [n['id']]);
                                        await state.load();
                                      },
                                    ),
                                    IconButton(
                                  icon: Icon(
                                      n['favorite'] == 1
                                          ? Icons.star
                                          : Icons.star_border),
                                  onPressed: () async {
                                    await state.db.db.update(
                                        'notes',
                                        {
                                          'favorite':
                                              n['favorite'] == 1 ? 0 : 1
                                        },
                                        where: 'id = ?',
                                        whereArgs: [n['id']]);
                                    await state.load();
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

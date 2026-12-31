import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

/// File OS (Phase 1): local document *records*.
/// The system document picker + PDF text extraction/indexing land in
/// Phase 2; paths here are stored as references and validated honestly.
class FilesScreen extends StatelessWidget {
  const FilesScreen(this.state, {super.key});
  final AppState state;

  Future<void> _add(BuildContext context) async {
    final v = await showInputDialog(context, title: 'Add file record',
        hints: [
          'File name (e.g. ICT-Chapter-1.pdf)',
          'Path on device (optional)',
          'Category (Study, Project, …)',
          'Notes (optional)',
        ]);
    if (v == null || v.first.isEmpty) return;
    await state.db.db.insert('file_records', {
      'id': newId(),
      'name': v[0],
      'path': v[1],
      'category': v[2].isEmpty ? 'General' : v[2],
      'notes': v[3],
      'created_at': nowIso(),
    });
    await state.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('File OS')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _add(context),
          child: const Icon(Icons.add),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                  'Document records are stored locally. If a file is moved/deleted on the device, its record stays but the file may no longer open — the picker/extraction phase will handle that gracefully.'),
            ),
            if (state.fileRecords.isEmpty)
              const EmptyState('No file records yet. Tap + to add one.')
            else
              for (final f in state.fileRecords)
                Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text('${f['name']}'),
                    subtitle: Text(
                        '${f['category']}${(f['path'] as String?)?.isNotEmpty == true ? '\n${f['path']}' : '\n(no path stored)'}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await state.db.db.delete('file_records',
                            where: 'id = ?', whereArgs: [f['id']]);
                        await state.load();
                      },
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

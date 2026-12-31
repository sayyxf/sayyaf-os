import 'package:flutter/material.dart';
import 'package:sayyaf_os/core/prayer_times.dart';
import 'package:sayyaf_os/core/rule_ai.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class _Msg {
  _Msg(this.text, this.fromUser, {this.action});
  final String text;
  final bool fromUser;
  final AiAction? action;
}

class AiScreen extends StatefulWidget {
  const AiScreen(this.state, {super.key});
  final AppState state;
  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _controller = TextEditingController();
  final _messages = <_Msg>[];

  @override
  void initState() {
    super.initState();
    _messages.add(_Msg(
        'As-salāmu ʿalaykum. I\'m the built-in offline assistant. No AI model is installed yet, so I use safe local rules over your real records — try "today\'s plan", "savings", or "add task: Revise ICT".',
        false));
  }

  AiContext _context() {
    final now = DateTime.now();
    final times = calculatePrayerTimes(
        date: now,
        latitude: widget.state.lat,
        longitude: widget.state.lng,
        asrFactor: widget.state.asrFactor);
    final (name, t) = times.nextAfter(now);
    final label =
        '$name at ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return widget.state.aiContext(label);
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    final reply = const RuleAiEngine().respond(text, _context());
    setState(() {
      _messages.add(_Msg(text, true));
      _messages.add(_Msg(reply.text, false, action: reply.action));
    });
  }

  Future<void> _confirm(_Msg msg) async {
    final action = msg.action!;
    final ok = await showConfirmDialog(
        context, 'Confirm AI action',
        'Save "${action.title}"? The AI only proposes — nothing runs without your confirmation.');
    if (!ok) return;
    switch (action.type) {
      case AiActionType.createTask:
        await widget.state.db.db.insert('tasks', {
          'id': newId(),
          'title': action.title,
          'notes': 'Created via AI assistant (confirmed by you)',
          'due_date': dayIso(DateTime.now()),
          'priority': 1,
          'done': 0,
          'recurrence': '',
          'created_at': nowIso(),
        });
      case AiActionType.createNote:
        await widget.state.db.db.insert('notes', {
          'id': newId(),
          'title': action.title,
          'body': '',
          'tags': 'ai',
          'favorite': 0,
          'created_at': nowIso(),
          'updated_at': nowIso(),
        });
      case AiActionType.createJournal:
        await widget.state.db.db.insert('journal_entries', {
          'id': newId(),
          'title': action.title,
          'body': '',
          'mood': '',
          'tags': '',
          'date': dayIso(DateTime.now()),
          'created_at': nowIso(),
        });
    }
    await widget.state.load();
    if (!mounted) return;
    setState(() => _messages
        .add(_Msg('Saved: "${action.title}".', false)));
  }

  Future<void> _addMemory() async {
    final v = await showInputDialog(context, title: 'Add AI memory', hints: [
      'Kind (preference, goal, project…)',
      'Text to remember (stored only on this device)',
    ]);
    if (v == null || v.first.isEmpty || v[1].isEmpty) return;
    await widget.state.db.db.insert('ai_memories', {
      'id': newId(),
      'kind': v[0],
      'text': v[1],
      'created_at': nowIso(),
    });
    await widget.state.load();
  }

  Future<void> _registerModel() async {
    final v = await showInputDialog(context,
        title: 'Register local model (GGUF path)',
        hints: [
          'Model name',
          'Full path on device (e.g. /sdcard/Models/model-q4.gguf)',
          'Quantization (optional, e.g. Q4_K_M)',
        ]);
    if (v == null || v.first.isEmpty || v[1].isEmpty) return;
    await widget.state.db.db.insert('ai_models', {
      'id': newId(),
      'name': v[0],
      'path': v[1],
      'size_bytes': 0,
      'quantization': v[2],
      'created_at': nowIso(),
    });
    await widget.state.load();
    if (mounted) {
      showSnack(context,
          'Model registered. Native inference engine is not wired yet (Phase 2) — the app will not pretend to run it.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('AI Assistant'),
          actions: [
            IconButton(
              icon: const Icon(Icons.memory),
              tooltip: 'AI memory',
              onPressed: _addMemory,
            ),
            IconButton(
              icon: const Icon(Icons.folder_open),
              tooltip: 'Register model',
              onPressed: _registerModel,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: state.onlineMode
                  ? Colors.orange.withValues(alpha: 0.15)
                  : Colors.green.withValues(alpha: 0.12),
              child: Text(state.onlineMode
                  ? '🌐 Online mode ON — core features still work offline; no data is sent automatically.'
                  : '🔒 Offline mode — everything stays on this device. ${state.models.isEmpty ? 'Rule-based assistant active.' : '${state.models.length} model(s) registered (engine pending).'}'),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, i) {
                  final m = _messages[i];
                  return Align(
                    alignment:
                        m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Card(
                      color: m.fromUser
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.text),
                            if (m.action != null)
                              TextButton.icon(
                                onPressed: () => _confirm(m),
                                icon: const Icon(Icons.check),
                                label: const Text('Confirm & save'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (state.aiMemories.isNotEmpty)
              ExpansionTile(
                title: const Text('AI memory (local, editable)'),
                children: [
                  for (final mem in state.aiMemories)
                    ListTile(
                      title: Text('${mem['text']}'),
                      subtitle: Text('${mem['kind']}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await state.db.db.delete('ai_memories',
                              where: 'id = ?', whereArgs: [mem['id']]);
                          await state.load();
                        },
                      ),
                    ),
                ],
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: Row(
                children: [
                  for (final s in [
                    "today's plan",
                    'savings',
                    'study',
                    'add task: Revise ICT',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(s),
                        onPressed: () {
                          _controller.text = s;
                          _send();
                        },
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                          hintText: 'Ask about today, savings, study…'),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _send,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

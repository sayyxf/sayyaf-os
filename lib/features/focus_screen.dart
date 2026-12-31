import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sayyaf_os/data/app_database.dart';
import 'package:sayyaf_os/data/app_state.dart';
import 'package:sayyaf_os/features/shared_widgets.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen(this.state, {super.key});
  final AppState state;
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  Timer? _timer;
  int _endEpochMs = 0;
  int _remainingSec = 25 * 60;
  int _presetMin = 25;
  bool _running = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    _endEpochMs =
        DateTime.now().millisecondsSinceEpoch + _remainingSec * 1000;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left =
          ((_endEpochMs - DateTime.now().millisecondsSinceEpoch) / 1000)
              .ceil();
      if (left <= 0) {
        _timer?.cancel();
        _finish();
      } else {
        setState(() => _remainingSec = left);
      }
    });
    setState(() => _running = true);
  }

  Future<void> _finish() async {
    setState(() {
      _running = false;
      _remainingSec = _presetMin * 60;
    });
    await widget.state.db.db.insert('focus_sessions', {
      'id': newId(),
      'minutes': _presetMin,
      'kind': 'Focus',
      'note': '',
      'date': dayIso(DateTime.now()),
      'created_at': nowIso(),
    });
    await widget.state.load();
    if (mounted) showSnack(context, 'Session complete — saved to history.');
  }

  String get _clock {
    final m = _remainingSec ~/ 60;
    final s = _remainingSec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }


  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Focus')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(_clock,
                        style: Theme.of(context)
                            .textTheme
                            .displayMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 16),
                    Wrap(spacing: 8, children: [
                      for (final m in [15, 25, 50, 90])
                        ChoiceChip(
                          label: Text('$m min'),
                          selected: _presetMin == m,
                          onSelected: _running
                              ? null
                              : (_) => setState(() {
                                    _presetMin = m;
                                    _remainingSec = m * 60;
                                  }),
                        ),
                    ]),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _toggle,
                      icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                      label: Text(_running ? 'Pause' : 'Start focus'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                        'Today: ${state.focusMinutesToday} min · All-time sessions: ${state.focusSessions.length}'),
                  ],
                ),
              ),
            ),
            const SectionTitle('Recent focus sessions'),
            if (state.focusSessions.isEmpty)
              const EmptyState('No completed sessions yet.')
            else
              for (final f in state.focusSessions.take(10))
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text('${f['minutes']} min · ${f['kind']}'),
                  subtitle: Text('${f['date']}'),
                ),
          ],
        ),
      ),
    );
  }
}

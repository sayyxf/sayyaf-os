/// Rule-based offline assistant.
///
/// Used when no local LLM is installed. It only reports numbers that exist
/// in [AiContext] (real DB records) and never executes an action by itself:
/// it returns an [AiAction] proposal that the UI must confirm.
class AiContext {
  const AiContext({
    required this.tasksDueToday,
    required this.openTasks,
    required this.studyPercent,
    required this.savingsSavedAmount,
    required this.savingsTarget,
    required this.focusMinutesToday,
    required this.nextPrayerLabel,
  });
  final int tasksDueToday;
  final int openTasks;
  final double studyPercent;
  final int savingsSavedAmount;
  final int savingsTarget;
  final int focusMinutesToday;
  final String nextPrayerLabel;
}

enum AiActionType { createTask, createNote, createJournal }

class AiAction {
  const AiAction(this.type, this.title);
  final AiActionType type;
  final String title;
}

class AiReply {
  const AiReply(this.text, {this.action});
  final String text;
  final AiAction? action;
}

class RuleAiEngine {
  const RuleAiEngine();

  AiReply respond(String raw, AiContext ctx) {
    final input = raw.trim();
    final lower = input.toLowerCase();
    if (input.isEmpty) {
      return const AiReply(
          'Type a command — try "today \'s plan", "savings", "study", '
          'or "add task: <title>".');
    }
    // --- Action proposals: require confirmation in the UI ---
    for (final prefix in ['add task:', 'task:', 'add task ']) {
      if (lower.startsWith(prefix)) {
        final title = input.substring(prefix.length).trim();
        if (title.isEmpty) {
          return const AiReply('What should the task be called?');
        }
        return AiReply('I can create the task "$title". Confirm to save it.',
            action: AiAction(AiActionType.createTask, title));
      }
    }
    for (final prefix in ['note:', 'add note:', 'add note ']) {
      if (lower.startsWith(prefix)) {
        final title = input.substring(prefix.length).trim();
        if (title.isEmpty) {
          return const AiReply('Write the note text after the colon.');
        }
        return AiReply('I can save that as a note. Confirm to save it.',
            action: AiAction(AiActionType.createNote, title));
      }
    }
    if (lower.startsWith('journal:')) {
      final title = input.substring('journal:'.length).trim();
      if (title.isEmpty) return const AiReply('Write the journal text first.');
      return AiReply('I can save that journal entry. Confirm to save it.',
          action: AiAction(AiActionType.createJournal, title));
    }
    // --- Read-only summaries from real records ---
    if (lower.contains('saving') || lower.contains('money')) {
      return AiReply('Savings: LKR ${ctx.savingsSavedAmount} saved of '
          'LKR ${ctx.savingsTarget} target (365-day challenge). '
          'Money is only marked saved when you tap it yourself.');
    }
    if (lower.contains('study') || lower.contains('exam')) {
      return AiReply(
          'Study progress: ${ctx.studyPercent.toStringAsFixed(0)}% of your '
          'topics are marked complete.');
    }
    if (lower.contains('prayer') || lower.contains('next prayer')) {
      return AiReply('Next prayer: ${ctx.nextPrayerLabel}');
    }
    if (lower.contains('focus') || lower.contains('pomodoro')) {
      return AiReply(
          'Focus today: ${ctx.focusMinutesToday} minutes. Open Focus OS to '
          'start a session.');
    }
    if (lower.contains('today') ||
        lower.contains('plan') ||
        lower.contains('summary') ||
        lower.contains('schedule')) {
      return AiReply(
          "Today's plan — tasks due today: ${ctx.tasksDueToday}, "
          'open tasks: ${ctx.openTasks}, study: '
          '${ctx.studyPercent.toStringAsFixed(0)}%, '
          'focus: ${ctx.focusMinutesToday} min, '
          'next prayer: ${ctx.nextPrayerLabel}.');
    }
    if (lower.contains('task') || lower.contains('deadline')) {
      return AiReply(
          'You have ${ctx.openTasks} open task(s), ${ctx.tasksDueToday} due '
          'today. Try "add task: <title>" and I\'ll ask you to confirm.');
    }
    if (lower.contains('help') || lower.contains('what can you')) {
      return AiReply('I am the built-in offline rule assistant (no AI model '
          'installed yet). I can: summarise today, savings, study and focus '
          'from your real records; and propose tasks/notes/journal '
          'entries that you confirm before anything is saved. '
          'Try "today\'s plan" or "add task: Revise ICT".');
    }
    return const AiReply(
        'I don\'t have a local AI model installed, so I can\'t answer that '
        'yet. I can still summarise your day ("today\'s plan"), savings, '
        'study or focus, and propose tasks/notes for you to confirm. '
        'Install a compatible model in Settings → AI models to enable chat.');
  }
}

/// Registry of locally-imported models. Registration is NOT inference:
/// the app honestly reports "no engine connected" until a native runtime
/// (llama.cpp / MLC) is wired in a later phase.
class LocalModelRecord {
  const LocalModelRecord({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.quantization,
  });
  final String name;
  final String path;
  final int sizeBytes;
  final String quantization;

  Map<String, Object?> toMap() => {
        'name': name,
        'path': path,
        'sizeBytes': sizeBytes,
        'quantization': quantization,
      };
  factory LocalModelRecord.fromMap(Map<String, Object?> m) =>
      LocalModelRecord(
        name: (m['name'] ?? 'model') as String,
        path: (m['path'] ?? '') as String,
        sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
        quantization: (m['quantization'] ?? '') as String,
      );
}

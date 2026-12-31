import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import 'package:sayyaf_os/core/rule_ai.dart';
import 'package:sayyaf_os/data/app_database.dart';

/// App-wide state backed by SQLite. Every getter reads real rows;
/// nothing is fabricated for the dashboard (spec §4 Module 01).
class AppState extends ChangeNotifier {
  AppState(this.db);
  final AppDatabase db;

  bool loaded = false;
  String themeMode = 'system'; // system | light | dark
  bool onlineMode = false; // default OFFLINE (spec §2.2)
  String currency = 'LKR';
  String userName = '';
  // Prayer location (spec Module 07) — Colombo default, user-editable.
  double lat = 6.9271, lng = 79.8612;
  int asrFactor = 1;
  String calcMethod = '18°/17°';

  List<Map<String, Object?>> tasks = [];
  List<Map<String, Object?>> subjects = [];
  List<Map<String, Object?>> topics = [];
  List<Map<String, Object?>> transactions = [];
  List<Map<String, Object?>> savingsDays = [];
  List<Map<String, Object?>> notes = [];
  List<Map<String, Object?>> journal = [];
  List<Map<String, Object?>> creatorProjects = [];
  List<Map<String, Object?>> habits = [];
  List<Map<String, Object?>> habitLogs = [];
  List<Map<String, Object?>> focusSessions = [];
  List<Map<String, Object?>> fileRecords = [];
  List<Map<String, Object?>> aiMemories = [];
  List<Map<String, Object?>> prayerLogs = [];
  List<Map<String, Object?>> dhikrLogs = [];
  List<Map<String, Object?>> aiModels = [];
  Map<String, Object?>? wellnessToday;

  Future<void> load() async {
    final s = await db.db.query('settings');
    final map = {for (final r in s) r['key'] as String: r['value'] as String};
    themeMode = map['themeMode'] ?? 'system';
    onlineMode = map['onlineMode'] == '1';
    currency = map['currency'] ?? 'LKR';
    userName = map['userName'] ?? '';
    lat = double.tryParse(map['lat'] ?? '') ?? lat;
    lng = double.tryParse(map['lng'] ?? '') ?? lng;
    asrFactor = int.tryParse(map['asrFactor'] ?? '') ?? 1;
    calcMethod = map['calcMethod'] ?? calcMethod;

    // Seed default subjects on first run (spec Module 02).
    final subjectCount = Sqflite.count(await db.db.rawQuery(
        'SELECT COUNT(*) c FROM subjects'));
    if (subjectCount == 0) {
      for (final name in [
        'ICT',
        'Engineering Technology',
        'Science for Technology'
      ]) {
        await db.db.insert('subjects', {'id': newId(), 'name': name});
      }
    }

    tasks = await db.db.query('tasks', orderBy: 'created_at DESC');
    subjects = await db.db.query('subjects', orderBy: 'name');
    topics = await db.db.query('study_topics', orderBy: 'updated_at DESC');
    transactions =
        await db.db.query('transactions', orderBy: 'created_at DESC');
    savingsDays = await db.db.query('savings_days', orderBy: 'day_index');
    notes = await db.db.query('notes', orderBy: 'updated_at DESC');
    journal = await db.db.query('journal_entries', orderBy: 'created_at DESC');
    creatorProjects =
        await db.db.query('creator_projects', orderBy: 'created_at DESC');
    habits = await db.db.query('habits', orderBy: 'name');
    habitLogs = await db.db.query('habit_logs');
    focusSessions =
        await db.db.query('focus_sessions', orderBy: 'created_at DESC');
    fileRecords = await db.db.query('file_records', orderBy: 'created_at DESC');
    aiMemories = await db.db.query('ai_memories', orderBy: 'created_at DESC');
    prayerLogs = await db.db.query('prayer_logs');
    dhikrLogs = await db.db.query('dhikr_logs');
    aiModels = await db.db.query('ai_models', orderBy: 'created_at DESC');
    final today = dayIso(DateTime.now());
    final w = await db.db.query('wellness_logs', where: 'date = ?', whereArgs: [today]);
    wellnessToday = w.isEmpty ? null : w.first;
    loaded = true;
    notifyListeners();
  }

  Future<void> setSetting(String key, String value) async {
    await db.db.insert(
        'settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
    await load();
  }

  // ---- derived values (real records only) ----
  int get openTasks => tasks.where((t) => t['done'] == 0).length;
  List<Map<String, Object?>> get tasksDueToday {
    final today = dayIso(DateTime.now());
    return tasks
        .where((t) => t['done'] == 0 && t['due_date'] == today)
        .toList();
  }

  double get studyPercent => topics.isEmpty
      ? 0
      : topics.where((t) => t['done'] == 1).length / topics.length * 100;

  int get savingsSavedAmount => savingsDays
      .where((d) => d['saved'] == 1)
      .fold<int>(0, (s, d) => s + ((d['amount'] as num).toInt()));
  bool get savingsPlanCreated => savingsDays.isNotEmpty;
  int get savingsTarget => savingsDays
      .fold<int>(0, (s, d) => s + ((d['amount'] as num).toInt()));

  int get focusMinutesToday {
    final today = dayIso(DateTime.now());
    return focusSessions
        .where((f) => f['date'] == today)
        .fold<int>(0, (s, f) => s + ((f['minutes'] as num).toInt()));
  }

  double get savingsBalance {
    var v = 0.0;
    for (final t in transactions) {
      final a = (t['amount'] as num).toDouble();
      v += t['is_income'] == 1 ? a : -a;
    }
    return v;
  }

  AiContext aiContext(String nextPrayerLabel) => AiContext(
        tasksDueToday: tasksDueToday.length,
        openTasks: openTasks,
        studyPercent: studyPercent,
        savingsSavedAmount: savingsSavedAmount,
        savingsTarget: savingsTarget,
        focusMinutesToday: focusMinutesToday,
        nextPrayerLabel: nextPrayerLabel,
      );

  List<LocalModelRecord> get models =>
      aiModels.map(LocalModelRecord.fromMap).toList();

  /// Universal search across local tables (spec §5.1). Simple LIKE ranking:
  /// title matches first, then body matches.
  Future<List<({String kind, String title, String subtitle})>> search(
      String q) async {
    final query = q.trim();
    if (query.isEmpty) return [];
    final like = '%$query%';
    final results = <({String kind, String title, String subtitle})>[];
    Future<void> scan(String table, String kind, List<String> cols,
        String titleCol) async {
      final where = cols.map((c) => '$c LIKE ?').join(' OR ');
      final rows = await db.db.query(table,
          where: where,
          whereArgs: List.filled(cols.length, like),
          limit: 20);
      for (final r in rows) {
        results.add((
          kind: kind,
          title: '${r[titleCol] ?? ''}',
          subtitle: cols
              .map((c) => '${r[c] ?? ''}')
              .where((s) => s.isNotEmpty)
              .join(' · ')
        ));
      }
    }

    await scan('tasks', 'Task', ['title', 'notes'], 'title');
    await scan('notes', 'Note', ['title', 'body'], 'title');
    await scan('study_topics', 'Study topic', ['title'], 'title');
    await scan('transactions', 'Transaction', ['title', 'category'], 'title');
    await scan('journal_entries', 'Journal', ['title', 'body'], 'title');
    await scan('creator_projects', 'Creator project', ['title'], 'title');
    await scan('file_records', 'File', ['name', 'notes'], 'name');
    return results;
  }
}

/// tiny helper so app_state doesn't need a top-level sqflite import clash
class Sqflite {
  static int count(List<Map<String, Object?>> rows) =>
      ((rows.first['c'] as num?)?.toInt() ?? 0);
}

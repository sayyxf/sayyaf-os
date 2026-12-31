import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();
String nowIso() => DateTime.now().toIso8601String();
String dayIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// SQLite schema v1. One database file, fully offline.
/// Tables are intentionally plain so a later Drift migration is mechanical.
class AppDatabase {
  AppDatabase._(this._db);
  final Database _db;
  Database get db => _db;

  static Future<AppDatabase> open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'sayyaf_os.db');
    final db = await openDatabase(path, version: 1, onCreate: _create);
    return AppDatabase._(db);
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY, title TEXT NOT NULL, notes TEXT NOT NULL DEFAULT '',
        due_date TEXT, priority INTEGER NOT NULL DEFAULT 1,
        done INTEGER NOT NULL DEFAULT 0, recurrence TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE subjects (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, exam_date TEXT)''');
    await db.execute('''
      CREATE TABLE study_topics (
        id TEXT PRIMARY KEY, subject_id TEXT NOT NULL, title TEXT NOT NULL,
        done INTEGER NOT NULL DEFAULT 0, confidence INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY, title TEXT NOT NULL, amount REAL NOT NULL,
        is_income INTEGER NOT NULL DEFAULT 0, category TEXT NOT NULL DEFAULT 'General',
        date TEXT NOT NULL, created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE savings_days (
        day_index INTEGER PRIMARY KEY, amount INTEGER NOT NULL,
        saved INTEGER NOT NULL DEFAULT 0, saved_date TEXT)''');
    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL DEFAULT '',
        tags TEXT NOT NULL DEFAULT '', favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE journal_entries (
        id TEXT PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL DEFAULT '',
        mood TEXT NOT NULL DEFAULT '', tags TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL, created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE creator_projects (
        id TEXT PRIMARY KEY, title TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'IDEA',
        priority INTEGER NOT NULL DEFAULT 1, deadline TEXT, notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE habits (
        id TEXT PRIMARY KEY, name TEXT NOT NULL,
        target_per_week INTEGER NOT NULL DEFAULT 7)''');
    await db.execute('''
      CREATE TABLE habit_logs (
        habit_id TEXT NOT NULL, date TEXT NOT NULL,
        PRIMARY KEY (habit_id, date))''');
    await db.execute('''
      CREATE TABLE focus_sessions (
        id TEXT PRIMARY KEY, minutes INTEGER NOT NULL,
        kind TEXT NOT NULL DEFAULT 'Focus', note TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL, created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE file_records (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, path TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'General', notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE ai_memories (
        id TEXT PRIMARY KEY, kind TEXT NOT NULL, text TEXT NOT NULL,
        created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE prayer_logs (
        date TEXT NOT NULL, prayer TEXT NOT NULL,
        PRIMARY KEY (date, prayer))''');
    await db.execute('''
      CREATE TABLE dhikr_logs (
        date TEXT NOT NULL, phrase TEXT NOT NULL, count INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (date, phrase))''');
    await db.execute('''
      CREATE TABLE ai_models (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, path TEXT NOT NULL,
        size_bytes INTEGER NOT NULL DEFAULT 0, quantization TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE wellness_logs (
        date TEXT PRIMARY KEY, water_ml INTEGER NOT NULL DEFAULT 0,
        sleep_hours REAL, mood TEXT NOT NULL DEFAULT '',
        walk_minutes INTEGER NOT NULL DEFAULT 0)''');
  }

  static const exportTables = [
    'tasks', 'subjects', 'study_topics', 'transactions', 'savings_days',
    'notes', 'journal_entries', 'creator_projects', 'habits', 'habit_logs',
    'focus_sessions', 'file_records', 'ai_memories', 'prayer_logs',
    'dhikr_logs', 'ai_models', 'wellness_logs', 'settings',
  ];

  /// Full backup as a map table->rows. Pure local JSON.
  Future<Map<String, List<Map<String, Object?>>>> exportAll() async {
    final out = <String, List<Map<String, Object?>>>{};
    for (final t in exportTables) {
      out[t] = await _db.query(t);
    }
    return out;
  }

  /// Restore a backup. Caller must confirm overwrite in the UI.
  Future<void> importAll(Map<String, dynamic> data) async {
    await _db.transaction((txn) async {
      for (final t in exportTables) {
        final rows = data[t];
        if (rows is! List) continue;
        await txn.delete(t);
        final batch = txn.batch();
        for (final r in rows) {
          if (r is Map) {
            batch.insert(t, Map<String, Object?>.from(
                r.map((k, v) => MapEntry(k.toString(), v))));
          }
        }
        await batch.commit(noResult: true);
      }
    });
  }
}

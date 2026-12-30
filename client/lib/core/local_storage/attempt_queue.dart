import 'package:sqflite/sqflite.dart';

class AttemptQueue {
  AttemptQueue(this.owner, {String? path}) : _path = path;
  final String owner;
  final String? _path;
  Future<Database>? _opening;

  static const schema = '''
CREATE TABLE attempts (
  attemptId TEXT PRIMARY KEY NOT NULL,
  owner TEXT NOT NULL,
  activityId TEXT NOT NULL,
  correct INTEGER NOT NULL,
  total INTEGER NOT NULL,
  durationMs INTEGER NOT NULL,
  reason TEXT
)''';
  static const insertSql =
      'INSERT INTO attempts (attemptId,owner,activityId,correct,total,durationMs) VALUES (?,?,?,?,?,?)';
  static const selectSql =
      'SELECT attemptId,activityId,correct,total,durationMs FROM attempts WHERE owner=? AND reason IS NULL ORDER BY rowid LIMIT 1';
  static const deleteSql =
      'DELETE FROM attempts WHERE owner=? AND attemptId=?';
  static const quarantineSql =
      'UPDATE attempts SET reason=? WHERE owner=? AND attemptId=?';

  Future<Database> _open() async {
    try {
      final path = _path ?? '${await getDatabasesPath()}/ppdk_progress.db';
      return await openDatabase(path, version: 1, singleInstance: false,
          onCreate: (db, _) => db.execute(schema));
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<Database> get db => _opening ??= _open();

  Future<void> save(String id, String activity, int total, int ms) async {
    // record() is called only after every round has been solved.
    await (await db).rawInsert(insertSql, [id, owner, activity, total, total, ms]);
  }

  Future<Map<String, Object?>?> first() async {
    final rows = await (await db).rawQuery(selectSql, [owner]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> acknowledge(String id) async {
    await (await db).rawDelete(deleteSql, [owner, id]);
  }

  Future<void> quarantine(String id, String reason) async {
    await (await db).rawUpdate(quarantineSql, [reason, owner, id]);
  }

  Future<void> close() async {
    final opening = _opening;
    if (opening != null) await (await opening).close();
  }
}

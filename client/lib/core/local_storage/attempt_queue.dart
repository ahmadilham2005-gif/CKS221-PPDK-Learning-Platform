import 'dart:convert';
import 'package:sqflite/sqflite.dart';

class AttemptQueue {
  AttemptQueue(this.owner, {String? path, this.legacyOwner}) : _path = path;
  final String owner;
  final String? legacyOwner;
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
  static const deleteSql = 'DELETE FROM attempts WHERE owner=? AND attemptId=?';
  static const quarantineSql =
      'UPDATE attempts SET reason=? WHERE owner=? AND attemptId=?';

  Future<Database> _open() async {
    try {
      final path = _path ?? '${await getDatabasesPath()}/ppdk_progress.db';
      final database = await openDatabase(path,
          version: 1,
          singleInstance: false,
          onCreate: (db, _) => db.execute(schema));
      try {
        final oldPath =
            '${path.substring(0, path.lastIndexOf('/') + 1)}g9_queue.db';
        if (legacyOwner != null && await databaseExists(oldPath)) {
          await migrateLegacy(database, oldPath, legacyOwner!);
        }
        return database;
      } catch (_) {
        await database.close();
        rethrow;
      }
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  // Copy only this API/account pair. Commit before deleting the original.
  // A crash between commits is safe because the attempt ID is unchanged.
  Future<void> migrateLegacy(Database target, String path, String scope) async {
    final old = await openDatabase(path, singleInstance: false);
    try {
      await old.transaction((source) async {
        final rows = await source
            .query('attempts', where: 'owner=?', whereArgs: [scope]);
        for (final row in rows) {
          try {
            final data = jsonDecode(row['payload'] as String);
            if (data is! Map ||
                data['attemptId'] != row['id'] ||
                data['activityId'] is! String ||
                data['total'] is! int ||
                data['correct'] is! int ||
                data['durationMs'] is! int) {
              continue;
            }
            final values = <String, Object?>{
              'owner': owner,
              'attemptId': row['id'],
              'activityId': data['activityId'],
              'correct': data['correct'],
              'total': data['total'],
              'durationMs': data['durationMs'],
              'reason': row['rejected'] == 0 ? null : 'Previously rejected'
            };
            await target.insert('attempts', values,
                conflictAlgorithm: ConflictAlgorithm.ignore);
            final saved = await target.query('attempts',
                where: 'attemptId=?', whereArgs: [row['id']]);
            if (saved.length == 1 &&
                values.keys.every((k) => saved.single[k] == values[k])) {
              await source.delete('attempts',
                  where: 'id=? AND owner=?', whereArgs: [row['id'], scope]);
            }
          } on FormatException {
            continue;
          }
        }
      });
    } finally {
      await old.close();
    }
  }

  Future<(int, int)> counts() async {
    final result = (await (await db).rawQuery(
            'SELECT COUNT(*) AS n, COUNT(reason) AS rejected FROM attempts WHERE owner=?',
            [owner]))
        .single;
    final rejected = result['rejected'] as int;
    return ((result['n'] as int) - rejected, rejected);
  }

  Future<Database> get db => _opening ??= _open();

  Future<void> save(String id, String activity, int total, int ms) async {
    // record() is called only after every round has been solved.
    await (await db)
        .rawInsert(insertSql, [id, owner, activity, total, total, ms]);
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

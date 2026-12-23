import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../database/database_service.dart';
import '../models/timer_session_model.dart';

/// Active state and completed history share one transaction. Reopening the app
/// after a process kill cannot insert the same completion twice.
class TimerRepository {
  Future<Map<String, dynamic>?> load() async {
    final db = await DatabaseService.instance.database;
    final rows = await db.query('active_timer', where: 'id = 1');
    return rows.isEmpty
        ? null
        : jsonDecode(rows.single['payload'] as String) as Map<String, dynamic>;
  }

  Future<void> save(Map<String, dynamic>? state) async {
    final db = await DatabaseService.instance.database;
    if (state == null) {
      await db.delete('active_timer');
    } else {
      await db.insert('active_timer', {
        'id': 1,
        'payload': jsonEncode(state),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  /// 최근 세션부터. 연속 일수를 셀 수 있도록 하루 여러 번 써도 몇 달치를 읽는다.
  Future<List<TimerSessionModel>> recentSessions({int limit = 500}) async {
    final db = await DatabaseService.instance.database;
    final rows = await db.query(
      'timer_sessions',
      orderBy: 'started_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(TimerSessionModel.fromMap).toList();
  }

  Future<void> finish(
    Map<String, dynamic> session,
    Map<String, dynamic>? state,
  ) async {
    final db = await DatabaseService.instance.database;
    await db.transaction((txn) async {
      await txn.insert('timer_sessions', session);
      await txn.delete('active_timer');
      if (state != null) {
        await txn.insert('active_timer', {
          'id': 1,
          'payload': jsonEncode(state),
        });
      }
    });
  }
}

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:work_register/models/work_session.dart';

class WorkSessionRepository {
  static const _databaseName = 'work_register.db';
  static const _tableName = 'work_sessions';

  Database? _db;

  Future<void> init() async {
    if (_db != null) {
      return;
    }

    final databasePath = await getDatabasesPath();
    final path = p.join(databasePath, _databaseName);

    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            clock_in TEXT NOT NULL,
            clock_out TEXT,
            note TEXT,
            latitude REAL,
            longitude REAL
          )
        ''');
      },
    );
  }

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('WorkSessionRepository.init() must be called first.');
    }
    return db;
  }

  Future<List<WorkSession>> fetchAllSessions() async {
    final rows = await _database.query(_tableName, orderBy: 'clock_in DESC');
    return rows.map(WorkSession.fromMap).toList();
  }

  Future<WorkSession?> fetchActiveSession() async {
    final rows = await _database.query(
      _tableName,
      where: 'clock_out IS NULL',
      orderBy: 'clock_in DESC',
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return WorkSession.fromMap(rows.first);
  }

  Future<WorkSession> clockIn({
    String? note,
    double? latitude,
    double? longitude,
  }) async {
    final now = DateTime.now();
    final id = await _database.insert(_tableName, {
      'clock_in': now.toIso8601String(),
      'note': _normalizeNote(note),
      'latitude': latitude,
      'longitude': longitude,
    });

    return WorkSession(
      id: id,
      clockIn: now,
      note: _normalizeNote(note),
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<WorkSession?> clockOutActiveSession({String? note}) async {
    final active = await fetchActiveSession();
    if (active == null) {
      return null;
    }

    final now = DateTime.now();
    final mergedNote = _mergeNotes(active.note, note);

    await _database.update(
      _tableName,
      {'clock_out': now.toIso8601String(), 'note': mergedNote},
      where: 'id = ?',
      whereArgs: [active.id],
    );

    return active.copyWith(clockOut: now, note: mergedNote);
  }

  String? _normalizeNote(String? note) {
    final trimmed = note?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  String? _mergeNotes(String? existing, String? incoming) {
    final existingNote = _normalizeNote(existing);
    final incomingNote = _normalizeNote(incoming);

    if (existingNote == null) {
      return incomingNote;
    }
    if (incomingNote == null) {
      return existingNote;
    }

    if (existingNote == incomingNote) {
      return existingNote;
    }

    return '$existingNote | $incomingNote';
  }
}

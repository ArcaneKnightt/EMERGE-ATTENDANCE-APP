import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/attendance.dart';
import '../models/attendance_session.dart';
import '../models/member.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    _database = await _initDB('cnest_attendance.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE members (
        srn TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        team TEXT NOT NULL,
        semester TEXT NOT NULL,
        branch TEXT NOT NULL,
        designation TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        created_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        srn TEXT NOT NULL,
        status TEXT NOT NULL,
        timestamp TEXT,
        method TEXT NOT NULL,
        UNIQUE(session_id, srn) ON CONFLICT REPLACE,
        FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE CASCADE,
        FOREIGN KEY (srn) REFERENCES members (srn) ON DELETE CASCADE
      )
    ''');
  }

  /// Inserts or updates the unified list of members without erasing existing attendance records.
  Future<void> upsertMembers(List<Member> members) async {
    final db = await database;
    final batch = db.batch();
    for (final member in members) {
      batch.insert(
        'members',
        member.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Member>> getAllMembers() async {
    final db = await database;
    final rows = await db.query('members', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Member.fromMap).toList();
  }

  Future<Member?> getMemberBySrn(String srn) async {
    final db = await database;
    final normalized = Member.normalizeSrn(srn);
    final rows = await db.query(
      'members',
      where: 'UPPER(srn) = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Member.fromMap(rows.first);
  }

  /// Ensures a default attendance session exists and returns the active session.
  Future<AttendanceSession> ensureActiveSession(List<Member> members) async {
    final db = await database;
    final activeRows = await db.query(
      'sessions',
      where: 'is_active = 1',
      orderBy: 'id DESC',
      limit: 1,
    );

    if (activeRows.isNotEmpty) {
      final session = AttendanceSession.fromMap(activeRows.first);
      await _initializeSessionAttendanceIfMissing(session.id!, members);
      return session;
    }

    // Check if any session exists at all
    final allRows = await db.query('sessions', orderBy: 'id DESC', limit: 1);
    if (allRows.isNotEmpty) {
      final latest = AttendanceSession.fromMap(allRows.first);
      await db.update(
        'sessions',
        {'is_active': 1},
        where: 'id = ?',
        whereArgs: [latest.id],
      );
      await _initializeSessionAttendanceIfMissing(latest.id!, members);
      return AttendanceSession(
        id: latest.id,
        title: latest.title,
        createdAt: latest.createdAt,
        isActive: true,
      );
    }

    // Create initial default session based on current date
    final now = DateTime.now();
    final defaultTitle = 'Session - ${DateFormat('dd MMM yyyy').format(now)}';
    return await createNewSession(defaultTitle, members);
  }

  /// Creates a new attendance session, sets it as active, and initializes all members as ABSENT.
  Future<AttendanceSession> createNewSession(
    String title,
    List<Member> members,
  ) async {
    final db = await database;
    final now = DateTime.now();

    return await db.transaction((txn) async {
      await txn.update('sessions', {'is_active': 0});

      final sessionId = await txn.insert('sessions', {
        'title': title.trim().isEmpty
            ? 'Session - ${DateFormat('dd MMM yyyy, hh:mm a').format(now)}'
            : title.trim(),
        'created_at': now.toIso8601String(),
        'is_active': 1,
      });

      final batch = txn.batch();
      for (final member in members) {
        batch.insert('attendance', {
          'session_id': sessionId,
          'srn': member.srn,
          'status': AttendanceStatus.absent.label,
          'timestamp': null,
          'method': MarkingMethod.none.label,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);

      return AttendanceSession(
        id: sessionId,
        title: title.trim(),
        createdAt: now,
        isActive: true,
      );
    });
  }

  Future<void> _initializeSessionAttendanceIfMissing(
    int sessionId,
    List<Member> members,
  ) async {
    final db = await database;
    final batch = db.batch();
    for (final member in members) {
      batch.insert('attendance', {
        'session_id': sessionId,
        'srn': member.srn,
        'status': AttendanceStatus.absent.label,
        'timestamp': null,
        'method': MarkingMethod.none.label,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<void> setActiveSession(int sessionId, List<Member> members) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('sessions', {'is_active': 0});
      await txn.update(
        'sessions',
        {'is_active': 1},
        where: 'id = ?',
        whereArgs: [sessionId],
      );
    });
    await _initializeSessionAttendanceIfMissing(sessionId, members);
  }

  Future<List<AttendanceSession>> getAllSessions() async {
    final db = await database;
    final rows = await db.query('sessions', orderBy: 'id DESC');
    return rows.map(AttendanceSession.fromMap).toList();
  }

  Future<Map<String, AttendanceRecord>> getAttendanceForSession(
    int sessionId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'attendance',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );

    final map = <String, AttendanceRecord>{};
    for (final row in rows) {
      final record = AttendanceRecord.fromMap(row);
      map[record.srn] = record;
    }
    return map;
  }

  Future<AttendanceRecord> updateAttendance({
    required int sessionId,
    required String srn,
    required AttendanceStatus status,
    required MarkingMethod method,
  }) async {
    final db = await database;
    final normalizedSrn = Member.normalizeSrn(srn);
    final now = status == AttendanceStatus.present ? DateTime.now() : null;
    final actualMethod = status == AttendanceStatus.present
        ? method
        : MarkingMethod.none;

    final record = AttendanceRecord(
      sessionId: sessionId,
      srn: normalizedSrn,
      status: status,
      timestamp: now,
      method: actualMethod,
    );

    await db.insert(
      'attendance',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return record;
  }

  /// Resets all members in the specified session back to ABSENT (Present = 0).
  Future<void> resetSessionAttendance(
    int sessionId,
    List<Member> members,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'attendance',
        where: 'session_id = ?',
        whereArgs: [sessionId],
      );
      final batch = txn.batch();
      for (final member in members) {
        batch.insert('attendance', {
          'session_id': sessionId,
          'srn': member.srn,
          'status': AttendanceStatus.absent.label,
          'timestamp': null,
          'method': MarkingMethod.none.label,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  /// Close and reset database instance (useful for testing)
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }
}


import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/attendance.dart';
import '../models/attendance_session.dart';
import '../models/member.dart';
import '../utils/constants.dart';
import 'excel_import_service.dart';

enum ScanResultType {
  markedPresent,
  alreadyPresent,
  notFound,
}

class ScanOutcome {
  final ScanResultType type;
  final String scannedSrn;
  final Member? member;
  final AttendanceRecord? record;
  final String message;

  const ScanOutcome({
    required this.type,
    required this.scannedSrn,
    this.member,
    this.record,
    required this.message,
  });
}

class TeamStats {
  final String team;
  final int total;
  final int present;
  final int absent;

  const TeamStats({
    required this.team,
    required this.total,
    required this.present,
    required this.absent,
  });

  double get percentage => total == 0 ? 0.0 : (present / total) * 100.0;
}

class SessionSummary {
  final AttendanceSession session;
  final int totalMembers;
  final int presentCount;
  final int absentCount;
  final Map<String, AttendanceRecord> records;

  const SessionSummary({
    required this.session,
    required this.totalMembers,
    required this.presentCount,
    required this.absentCount,
    required this.records,
  });

  double get percentage =>
      totalMembers == 0 ? 0.0 : (presentCount / totalMembers) * 100.0;
}

class AttendanceService extends ChangeNotifier {
  final DatabaseHelper _dbHelper;
  final ExcelImportService _excelService;

  AttendanceService({
    DatabaseHelper? dbHelper,
    ExcelImportService? excelService,
  }) : _dbHelper = dbHelper ?? DatabaseHelper.instance,
       _excelService = excelService ?? ExcelImportService();

  bool _isLoading = true;
  String? _errorMessage;
  List<Member> _members = [];
  Map<String, Member> _memberBySrn = {};
  AttendanceSession? _currentSession;
  List<AttendanceSession> _sessions = [];
  Map<String, AttendanceRecord> _currentAttendance = {};

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Member> get members => List.unmodifiable(_members);
  AttendanceSession? get currentSession => _currentSession;
  List<AttendanceSession> get sessions => List.unmodifiable(_sessions);
  Map<String, AttendanceRecord> get currentAttendance =>
      Map.unmodifiable(_currentAttendance);

  int get totalMembers => _members.length;

  int get presentCount => _members
      .where((m) => getMemberStatus(m.srn) == AttendanceStatus.present)
      .length;

  int get absentCount => totalMembers - presentCount;

  double get attendancePercentage =>
      totalMembers == 0 ? 0.0 : (presentCount / totalMembers) * 100.0;

  /// Initializes the service: parses the Excel workbook, populates SQLite, and loads the active session.
  Future<void> initialize({String? overrideExcelPath}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final importedMembers = await _excelService.loadMembersFromExcel(
        overrideFilePath: overrideExcelPath,
      );
      await _dbHelper.upsertMembers(importedMembers);

      _members = await _dbHelper.getAllMembers();
      _memberBySrn = {for (final m in _members) m.srn: m};

      _currentSession = await _dbHelper.ensureActiveSession(_members);
      _sessions = await _dbHelper.getAllSessions();
      _currentAttendance = await _dbHelper.getAttendanceForSession(
        _currentSession!.id!,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  AttendanceStatus getMemberStatus(String srn) {
    final normalized = Member.normalizeSrn(srn);
    return _currentAttendance[normalized]?.status ?? AttendanceStatus.absent;
  }

  AttendanceRecord? getMemberRecord(String srn) {
    final normalized = Member.normalizeSrn(srn);
    return _currentAttendance[normalized];
  }

  Member? findMemberByExactSrn(String srn) {
    final normalized = Member.normalizeSrn(srn);
    return _memberBySrn[normalized];
  }

  /// Searches members by partial or full SRN or name (case-insensitive).
  List<Member> searchMembersBySrnOrName(String query) {
    final q = query.trim().toUpperCase();
    if (q.isEmpty) return _members;
    return _members.where((m) {
      return m.srn.toUpperCase().contains(q) ||
          m.name.toUpperCase().contains(q);
    }).toList();
  }

  /// Processes a scanned barcode or manual SRN submission.
  /// Never toggles a present member back to absent when scanned again.
  Future<ScanOutcome> markPresentBySrn(
    String rawSrn, {
    required MarkingMethod method,
  }) async {
    final normalizedSrn = Member.normalizeSrn(rawSrn);
    if (normalizedSrn.isEmpty) {
      return const ScanOutcome(
        type: ScanResultType.notFound,
        scannedSrn: '',
        message: 'Empty barcode or SRN.',
      );
    }

    final member = _memberBySrn[normalizedSrn];
    if (member == null) {
      return ScanOutcome(
        type: ScanResultType.notFound,
        scannedSrn: normalizedSrn,
        message: 'Member not found for SRN "$normalizedSrn".',
      );
    }

    if (_currentSession == null) {
      return ScanOutcome(
        type: ScanResultType.notFound,
        scannedSrn: normalizedSrn,
        member: member,
        message: 'No active attendance session available.',
      );
    }

    final existingRecord = _currentAttendance[normalizedSrn];
    if (existingRecord != null &&
        existingRecord.status == AttendanceStatus.present) {
      return ScanOutcome(
        type: ScanResultType.alreadyPresent,
        scannedSrn: normalizedSrn,
        member: member,
        record: existingRecord,
        message: '${member.name} ($normalizedSrn) is already marked PRESENT.',
      );
    }

    final updatedRecord = await _dbHelper.updateAttendance(
      sessionId: _currentSession!.id!,
      srn: normalizedSrn,
      status: AttendanceStatus.present,
      method: method,
    );

    _currentAttendance[normalizedSrn] = updatedRecord;
    notifyListeners();

    return ScanOutcome(
      type: ScanResultType.markedPresent,
      scannedSrn: normalizedSrn,
      member: member,
      record: updatedRecord,
      message: '${member.name} marked PRESENT.',
    );
  }

  /// Explicitly sets a member's attendance status (PRESENT or ABSENT) from the directory or details view.
  Future<void> setMemberAttendanceStatus({
    required String srn,
    required AttendanceStatus status,
    MarkingMethod method = MarkingMethod.manual,
  }) async {
    if (_currentSession == null) return;
    final normalizedSrn = Member.normalizeSrn(srn);
    if (!_memberBySrn.containsKey(normalizedSrn)) return;

    final updated = await _dbHelper.updateAttendance(
      sessionId: _currentSession!.id!,
      srn: normalizedSrn,
      status: status,
      method: method,
    );

    _currentAttendance[normalizedSrn] = updated;
    notifyListeners();
  }

  /// Computes team-wise attendance statistics dynamically for all 6 CNEST teams.
  List<TeamStats> getTeamStatistics() {
    final List<TeamStats> stats = [];
    for (final team in AppConstants.teams) {
      final teamMembers = _members
          .where((m) => m.team.toUpperCase() == team)
          .toList();
      final total = teamMembers.length;
      final present = teamMembers
          .where((m) => getMemberStatus(m.srn) == AttendanceStatus.present)
          .length;
      stats.add(
        TeamStats(
          team: team,
          total: total,
          present: present,
          absent: total - present,
        ),
      );
    }
    return stats;
  }

  /// Creates a new attendance session without overwriting previous sessions.
  Future<AttendanceSession> startNewSession(String title) async {
    final newSession = await _dbHelper.createNewSession(title, _members);
    _currentSession = newSession;
    _sessions = await _dbHelper.getAllSessions();
    _currentAttendance = await _dbHelper.getAttendanceForSession(
      newSession.id!,
    );
    notifyListeners();
    return newSession;
  }

  /// Resets the current active session so all 52 members are marked ABSENT (Present = 0).
  Future<void> resetCurrentSessionAttendance() async {
    if (_currentSession == null) return;
    await _dbHelper.resetSessionAttendance(_currentSession!.id!, _members);
    _currentAttendance = await _dbHelper.getAttendanceForSession(
      _currentSession!.id!,
    );
    notifyListeners();
  }

  /// Switches the active session so the user can view or manage a previous session.
  Future<void> switchSession(int sessionId) async {
    await _dbHelper.setActiveSession(sessionId, _members);
    _sessions = await _dbHelper.getAllSessions();
    _currentSession = _sessions.firstWhere((s) => s.id == sessionId);
    _currentAttendance = await _dbHelper.getAttendanceForSession(sessionId);
    notifyListeners();
  }

  /// Retrieves summary statistics and records for all sessions (for History screen).
  Future<List<SessionSummary>> getAllSessionSummaries() async {
    final allSessions = await _dbHelper.getAllSessions();
    final List<SessionSummary> summaries = [];

    for (final session in allSessions) {
      final records = await _dbHelper.getAttendanceForSession(session.id!);
      int present = 0;
      for (final member in _members) {
        if (records[member.srn]?.status == AttendanceStatus.present) {
          present++;
        }
      }
      summaries.add(
        SessionSummary(
          session: session,
          totalMembers: _members.length,
          presentCount: present,
          absentCount: _members.length - present,
          records: records,
        ),
      );
    }
    return summaries;
  }
}


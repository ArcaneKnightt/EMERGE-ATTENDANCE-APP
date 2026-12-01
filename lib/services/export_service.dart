import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/attendance.dart';
import '../models/attendance_session.dart';
import '../models/member.dart';

enum ExportFilterType {
  all,
  presentOnly,
  absentOnly,
  byTeam,
}

class ExportService {
  static const List<String> headers = [
    'SL. NO',
    'NAME',
    'SRN',
    'TEAM',
    'BRANCH',
    'SEMESTER',
    'ATTENDANCE STATUS',
    'ATTENDANCE TIME',
    'MARKING METHOD',
  ];

  /// Generates a CSV string for the given members and attendance records.
  String generateCsvContent({
    required List<Member> members,
    required Map<String, AttendanceRecord> attendanceMap,
    ExportFilterType filterType = ExportFilterType.all,
    String? teamFilter,
  }) {
    final filteredMembers = members.where((member) {
      final record = attendanceMap[member.srn];
      final status = record?.status ?? AttendanceStatus.absent;

      switch (filterType) {
        case ExportFilterType.all:
          return true;
        case ExportFilterType.presentOnly:
          return status == AttendanceStatus.present;
        case ExportFilterType.absentOnly:
          return status == AttendanceStatus.absent;
        case ExportFilterType.byTeam:
          if (teamFilter == null || teamFilter.trim().isEmpty) return true;
          return member.team.toUpperCase() == teamFilter.toUpperCase().trim();
      }
    }).toList();

    filteredMembers.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    final List<List<dynamic>> rows = [headers];
    final timeFormatter = DateFormat('dd MMM yyyy, hh:mm:ss a');

    for (int i = 0; i < filteredMembers.length; i++) {
      final member = filteredMembers[i];
      final record = attendanceMap[member.srn];
      final status = record?.status ?? AttendanceStatus.absent;
      final timestampStr =
          (status == AttendanceStatus.present && record?.timestamp != null)
          ? timeFormatter.format(record!.timestamp!)
          : '-';
      final methodStr = status == AttendanceStatus.present
          ? (record?.method.label ?? MarkingMethod.manual.label)
          : '-';

      rows.add([
        i + 1,
        member.name,
        member.srn,
        member.team,
        member.branch,
        member.semester,
        status.label,
        timestampStr,
        methodStr,
      ]);
    }

    return csv.encode(rows);
  }

  /// Writes the CSV content to a file and invokes the Android native share/save dialog.
  Future<File> exportAndShareCsv({
    required AttendanceSession session,
    required List<Member> members,
    required Map<String, AttendanceRecord> attendanceMap,
    required ExportFilterType filterType,
    String? teamFilter,
  }) async {
    final csvData = generateCsvContent(
      members: members,
      attendanceMap: attendanceMap,
      filterType: filterType,
      teamFilter: teamFilter,
    );

    final directory = await getTemporaryDirectory();
    final sanitizedTitle = session.title
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final suffix = switch (filterType) {
      ExportFilterType.all => 'Complete',
      ExportFilterType.presentOnly => 'Present_Only',
      ExportFilterType.absentOnly => 'Absent_Only',
      ExportFilterType.byTeam => 'Team_${teamFilter ?? 'All'}',
    };

    final fileName = 'CNEST_Attendance_${sanitizedTitle}_$suffix.csv';
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(csvData);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'CNEST Attendance - ${session.title} ($suffix)',
        text: 'Exported CNEST Attendance CSV for ${session.title} ($suffix).',
      ),
    );

    return file;
  }
}


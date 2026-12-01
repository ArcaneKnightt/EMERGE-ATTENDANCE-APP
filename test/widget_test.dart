import 'dart:io';
import 'package:cnest_attendance/database/database_helper.dart';
import 'package:cnest_attendance/models/attendance.dart';
import 'package:cnest_attendance/services/attendance_service.dart';
import 'package:cnest_attendance/services/excel_import_service.dart';
import 'package:cnest_attendance/services/export_service.dart';
import 'package:cnest_attendance/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
  });

  test(
    'ExcelImportService parses all 6 sheets and extracts exactly 52 unique members',
    () async {
      final excelService = ExcelImportService();
      final file = File('CNEST 26 (1).xlsx');
      expect(file.existsSync(), isTrue);

      final members = excelService.parseExcelBytes(await file.readAsBytes());
      expect(members.length, equals(52));

      final teams = members.map((m) => m.team).toSet();
      expect(
        teams,
        containsAll(['LEADS', 'DESIGN', 'MEDIA', 'TECH', 'CONTENT', 'HR']),
      );

      // Verify specific members from different sheets and normalized SRNs
      final sushil = members.firstWhere((m) => m.srn == '02FE23BCS136');
      expect(sushil.name, equals('Sushil Chandaragi'));
      expect(sushil.team, equals('LEADS'));
      expect(sushil.designation, equals('Tech Lead'));

      // Verify lowercase/whitespace SRN normalization (e.g., ' 02FE24BME019  ' in MEDIA)
      final vikas = members.firstWhere((m) => m.srn == '02FE24BME019');
      expect(vikas.team, equals('MEDIA'));
    },
  );

  test(
    'AttendanceService workflow: scan, duplicate check, unknown SRN, manual toggle, session persistence, and CSV export',
    () async {
      final service = AttendanceService();
      await service.initialize(overrideExcelPath: 'CNEST 26 (1).xlsx');

      expect(service.isLoading, isFalse);
      expect(service.errorMessage, isNull);
      expect(service.totalMembers, equals(52));
      expect(service.presentCount, equals(0));
      expect(service.absentCount, equals(52));

      // 1. Scan valid SRN (case-insensitive with whitespace)
      final scan1 = await service.markPresentBySrn(
        ' 02fe23bcs136 ',
        method: MarkingMethod.barcode,
      );
      expect(scan1.type, equals(ScanResultType.markedPresent));
      expect(scan1.member?.name, equals('Sushil Chandaragi'));
      expect(service.presentCount, equals(1));
      expect(service.absentCount, equals(51));

      // 2. Scan same SRN again -> should return alreadyPresent and NOT toggle to absent
      final scan2 = await service.markPresentBySrn(
        '02FE23BCS136',
        method: MarkingMethod.barcode,
      );
      expect(scan2.type, equals(ScanResultType.alreadyPresent));
      expect(service.presentCount, equals(1));

      // 3. Scan unknown SRN -> should return notFound and not create record
      final scanUnknown = await service.markPresentBySrn(
        '02FE99XXX999',
        method: MarkingMethod.barcode,
      );
      expect(scanUnknown.type, equals(ScanResultType.notFound));
      expect(service.totalMembers, equals(52));
      expect(service.presentCount, equals(1));

      // 4. Manual toggle to absent updates statistics immediately
      await service.setMemberAttendanceStatus(
        srn: '02FE23BCS136',
        status: AttendanceStatus.absent,
      );
      expect(service.presentCount, equals(0));
      expect(service.absentCount, equals(52));

      // Mark 2 members present across LEADS and DESIGN
      await service.markPresentBySrn(
        '02FE23BCS136',
        method: MarkingMethod.barcode,
      );
      await service.markPresentBySrn(
        '02FE25BBM029',
        method: MarkingMethod.manual,
      );
      expect(service.presentCount, equals(2));

      // 5. Team statistics verification
      final teamStats = service.getTeamStatistics();
      final leadsStat = teamStats.firstWhere((t) => t.team == 'LEADS');
      expect(leadsStat.total, equals(6));
      expect(leadsStat.present, equals(1));
      expect(leadsStat.absent, equals(5));

      final designStat = teamStats.firstWhere((t) => t.team == 'DESIGN');
      expect(designStat.total, equals(8));
      expect(designStat.present, equals(1));

      // 6. Export CSV verification
      final exportService = ExportService();
      final csvAll = exportService.generateCsvContent(
        members: service.members,
        attendanceMap: service.currentAttendance,
        filterType: ExportFilterType.all,
      );
      expect(csvAll, contains('SL. NO,NAME,SRN,TEAM,BRANCH,SEMESTER'));
      expect(csvAll, contains('02FE23BCS136'));
      expect(csvAll, contains('BARCODE'));

      final csvPresent = exportService.generateCsvContent(
        members: service.members,
        attendanceMap: service.currentAttendance,
        filterType: ExportFilterType.presentOnly,
      );
      expect(csvPresent, contains('02FE23BCS136'));
      expect(csvPresent, contains('02FE25BBM029'));
      expect(csvPresent.contains('02FE24BEC044'), isFalse);

      // 7. Create a new session and verify previous session remains intact
      final firstSessionId = service.currentSession!.id!;
      await service.startNewSession('Evening General Body Meeting');
      expect(service.currentSession!.title, equals('Evening General Body Meeting'));
      expect(service.presentCount, equals(0));
      expect(service.absentCount, equals(52));

      final summaries = await service.getAllSessionSummaries();
      expect(summaries.length, greaterThanOrEqualTo(2));
      final firstSummary = summaries.firstWhere(
        (s) => s.session.id == firstSessionId,
      );
      expect(firstSummary.presentCount, equals(2));
    },
  );

  testWidgets('Home dashboard renders statistics and navigation bar', (
    WidgetTester tester,
  ) async {
    final service = AttendanceService();
    await tester.runAsync(() async {
      await service.initialize(overrideExcelPath: 'CNEST 26 (1).xlsx');
    });

    await tester.pumpWidget(CnestAttendanceApp(attendanceService: service));
    await tester.pump();

    expect(find.text('CNEST Attendance'), findsOneWidget);
    expect(find.text('52'), findsWidgets);
    expect(find.text('Scan Attendance'), findsOneWidget);
    expect(find.text('Manual Entry'), findsOneWidget);
    expect(find.text('Team-wise Attendance'), findsOneWidget);
  });
}

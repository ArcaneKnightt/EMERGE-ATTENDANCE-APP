import 'dart:io';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/member.dart';
import '../utils/constants.dart';

class ExcelImportService {
  static const List<String> expectedSheets = [
    'LEADS',
    'DESIGN',
    'MEDIA',
    'TECH',
    'CONTENT',
    'HR',
  ];

  /// Loads and parses the CNEST Excel workbook from bundled assets (or file path fallback).
  Future<List<Member>> loadMembersFromExcel({String? overrideFilePath}) async {
    Uint8List bytes;
    try {
      if (overrideFilePath != null && File(overrideFilePath).existsSync()) {
        bytes = await File(overrideFilePath).readAsBytes();
      } else {
        final byteData = await rootBundle.load(AppConstants.excelAssetPath);
        bytes = byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        );
      }
    } catch (e) {
      // Fallback: check current working directory if running in local test environment
      final localFile = File('CNEST 26 (1).xlsx');
      if (localFile.existsSync()) {
        bytes = await localFile.readAsBytes();
      } else {
        throw Exception(
          'Unable to locate Excel workbook "${AppConstants.excelAssetPath}". Please ensure the file is present and valid. ($e)',
        );
      }
    }

    return parseExcelBytes(bytes);
  }

  /// Parses raw Excel bytes into a deduplicated list of [Member] objects across all 6 sheets.
  List<Member> parseExcelBytes(Uint8List bytes) {
    final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (e) {
      throw Exception('The Excel workbook is corrupted or unreadable: $e');
    }

    if (excel.tables.isEmpty) {
      throw Exception('The Excel workbook contains no sheets.');
    }

    final Map<String, Member> uniqueMembers = {};

    // Process expected sheets in order first, then any remaining sheets
    final sheetNames = <String>[
      ...expectedSheets.where((s) => excel.tables.containsKey(s)),
      ...excel.tables.keys.where((s) => !expectedSheets.contains(s)),
    ];

    for (final sheetName in sheetNames) {
      final sheet = excel.tables[sheetName];
      if (sheet == null || sheet.rows.isEmpty) continue;

      final headerRow = sheet.rows.first;
      int nameIdx = -1;
      int srnIdx = -1;
      int semIdx = -1;
      int branchIdx = -1;
      int clusterIdx = -1;
      int designationIdx = -1;

      for (int i = 0; i < headerRow.length; i++) {
        final colText = _cellToString(headerRow[i]).toUpperCase().trim();
        if (colText == 'NAME' || colText.contains('FULL NAME')) {
          nameIdx = i;
        } else if (colText == 'SRN' || colText.contains('USN')) {
          srnIdx = i;
        } else if (colText == 'SEM' || colText.contains('SEMESTER')) {
          semIdx = i;
        } else if (colText == 'BRANCH' || colText.contains('DEPARTMENT')) {
          branchIdx = i;
        } else if (colText == 'CLUSTER' || colText == 'TEAM') {
          clusterIdx = i;
        } else if (colText == 'DESIGNATION' || colText == 'ROLE') {
          designationIdx = i;
        }
      }

      // Default positional fallback if header names vary unexpectedly
      if (nameIdx == -1) nameIdx = 1;
      if (srnIdx == -1) srnIdx = 2;

      for (int rowIndex = 1; rowIndex < sheet.rows.length; rowIndex++) {
        final row = sheet.rows[rowIndex];
        if (row.isEmpty) continue;

        final rawSrn = _getCellAt(row, srnIdx);
        final normalizedSrn = Member.normalizeSrn(rawSrn);
        if (normalizedSrn.isEmpty || normalizedSrn == 'SRN') continue;

        // Avoid duplicates across sheets
        if (uniqueMembers.containsKey(normalizedSrn)) continue;

        final rawName = _getCellAt(row, nameIdx);
        final cleanName = _formatName(
          rawName.isNotEmpty ? rawName : normalizedSrn,
        );

        final rawSem = _getCellAt(row, semIdx);
        final cleanSem = _normalizeSemester(rawSem);

        final rawBranch = _getCellAt(row, branchIdx);
        final cleanBranch = _normalizeBranch(rawBranch);

        final rawCluster = _getCellAt(row, clusterIdx);
        final cleanTeam = sheetName.trim().toUpperCase().isNotEmpty
            ? sheetName.trim().toUpperCase()
            : (rawCluster.isNotEmpty
                  ? rawCluster.trim().toUpperCase()
                  : 'CNEST');

        final rawDesignation = _getCellAt(row, designationIdx);
        final cleanDesignation = rawDesignation.isNotEmpty
            ? _formatTitle(rawDesignation)
            : (cleanTeam == 'LEADS' ? 'Lead' : '$cleanTeam Member');

        uniqueMembers[normalizedSrn] = Member(
          srn: normalizedSrn,
          name: cleanName,
          team: cleanTeam,
          semester: cleanSem,
          branch: cleanBranch,
          designation: cleanDesignation,
        );
      }
    }

    if (uniqueMembers.isEmpty) {
      throw Exception('No valid members with SRNs were found in the workbook.');
    }

    return uniqueMembers.values.toList();
  }

  String _getCellAt(List<Data?> row, int index) {
    if (index < 0 || index >= row.length) return '';
    return _cellToString(row[index]);
  }

  String _cellToString(Data? cell) {
    final val = cell?.value;
    if (val == null) return '';
    return switch (val) {
      TextCellValue() => val.value.toString().trim(),
      IntCellValue() => val.value.toString().trim(),
      DoubleCellValue() => val.value.toString().trim(),
      BoolCellValue() => val.value.toString().trim(),
      DateCellValue() =>
        '${val.year}-${val.month.toString().padLeft(2, '0')}-${val.day.toString().padLeft(2, '0')}',
      _ => val.toString().trim(),
    };
  }

  String _formatName(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) return 'Unknown Member';
    return trimmed
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          if (word.length <= 2 && word == word.toUpperCase()) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  String _formatTitle(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) return 'Member';
    return trimmed
        .split(' ')
        .map((w) {
          if (w.isEmpty) return '';
          if (w.toUpperCase() == 'HR' || w.toUpperCase() == 'AI') {
            return w.toUpperCase();
          }
          return w[0].toUpperCase() + w.substring(1).toLowerCase();
        })
        .join(' ');
  }

  String _normalizeSemester(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) return 'N/A';
    return trimmed
        .replaceAll(RegExp(r'sem', caseSensitive: false), 'Sem')
        .trim();
  }

  String _normalizeBranch(String raw) {
    final upper = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
    if (upper.isEmpty) return 'N/A';
    switch (upper) {
      case 'EC':
      case 'ECE':
        return 'ECE';
      case 'CS-AI':
      case 'CSE AI':
      case 'CSE-AI':
        return 'CSE-AI';
      case 'MECHANICAL':
        return 'Mechanical';
      case 'BIOMEDICAL':
        return 'Biomedical';
      case 'CHEMICAL':
        return 'Chemical';
      case 'CIVIL':
        return 'Civil';
      default:
        return upper;
    }
  }
}


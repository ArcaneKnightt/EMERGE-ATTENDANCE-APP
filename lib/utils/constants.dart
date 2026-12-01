import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'CNEST Attendance';
  static const String appSubtitle = 'Emerge • KLE Technological University';
  static const String excelAssetPath = 'assets/data/CNEST 26 (1).xlsx';

  static const List<String> teams = [
    'LEADS',
    'DESIGN',
    'MEDIA',
    'TECH',
    'CONTENT',
    'HR',
  ];

  // Cool Blue & Professional Palette
  static const Color primaryNavy = Color(0xFF0F2942);
  static const Color primaryBlue = Color(0xFF1B4F9C);
  static const Color accentBlue = Color(0xFF2563EB);
  static const Color lightBlueSurface = Color(0xFFEFF6FF);

  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color borderSubtle = Color(0xFFE2E8F0);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // Status Colors
  static const Color presentGreen = Color(0xFF16A34A);
  static const Color presentBg = Color(0xFFDCFCE7);
  static const Color presentBorder = Color(0xFF86EFAC);

  static const Color absentRed = Color(0xFFDC2626);
  static const Color absentGrey = Color(0xFF64748B);
  static const Color absentBg = Color(0xFFF1F5F9);
  static const Color absentBorder = Color(0xFFCBD5E1);

  static const Color warningAmber = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);

  static Color teamColor(String team) {
    switch (team.toUpperCase().trim()) {
      case 'LEADS':
        return const Color(0xFF1E3A8A);
      case 'DESIGN':
        return const Color(0xFF0284C7);
      case 'MEDIA':
        return const Color(0xFF4F46E5);
      case 'TECH':
        return const Color(0xFF0D9488);
      case 'CONTENT':
        return const Color(0xFF2563EB);
      case 'HR':
        return const Color(0xFF3B82F6);
      default:
        return primaryBlue;
    }
  }

  static IconData teamIcon(String team) {
    switch (team.toUpperCase().trim()) {
      case 'LEADS':
        return Icons.stars_rounded;
      case 'DESIGN':
        return Icons.palette_outlined;
      case 'MEDIA':
        return Icons.videocam_outlined;
      case 'TECH':
        return Icons.terminal_rounded;
      case 'CONTENT':
        return Icons.edit_note_rounded;
      case 'HR':
        return Icons.groups_outlined;
      default:
        return Icons.badge_outlined;
    }
  }
}


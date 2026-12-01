import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/attendance_service.dart';
import '../utils/constants.dart';
import '../widgets/attendance_card.dart';
import '../widgets/export_bottom_sheet.dart';
import '../widgets/manual_entry_sheet.dart';
import '../widgets/team_statistics.dart';

class HomeScreen extends StatelessWidget {
  final AttendanceService attendanceService;
  final VoidCallback onNavigateToScanner;
  final ValueChanged<String?> onNavigateToMembers;
  final VoidCallback onNavigateToHistory;

  const HomeScreen({
    super.key,
    required this.attendanceService,
    required this.onNavigateToScanner,
    required this.onNavigateToMembers,
    required this.onNavigateToHistory,
  });

  Future<void> _confirmAndCreateNewSession(BuildContext context) async {
    final now = DateTime.now();
    final controller = TextEditingController(
      text: 'Session - ${DateFormat('dd MMM yyyy, hh:mm a').format(now)}',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Start New Attendance Session?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppConstants.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Starting a new session will preserve your current session in History and reset all members to ABSENT for the new meeting/event.',
              style: TextStyle(
                fontSize: 13.5,
                color: AppConstants.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Session Name',
                filled: true,
                fillColor: AppConstants.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppConstants.primaryNavy,
            ),
            child: const Text('Create Session'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await attendanceService.startNewSession(controller.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('New attendance session started (Present: 0).'),
            backgroundColor: AppConstants.primaryNavy,
          ),
        );
      }
    }
    controller.dispose();
  }

  Future<void> _confirmAndResetCurrentSession(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Reset Attendance to 0?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppConstants.textPrimary,
          ),
        ),
        content: Text(
          'This will reset all 52 members in "${attendanceService.currentSession?.title ?? 'current session'}" back to ABSENT (Present = 0).\n\nTip: If you want to keep current records in History and start fresh, use "New Session" (+) instead.',
          style: const TextStyle(
            fontSize: 13.5,
            color: AppConstants.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppConstants.absentRed,
            ),
            child: const Text('Reset to 0'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await attendanceService.resetCurrentSessionAttendance();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Attendance reset to 0 (all 52 members marked ABSENT).'),
            backgroundColor: AppConstants.primaryNavy,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: attendanceService,
      builder: (context, _) {
        final sessionTitle =
            attendanceService.currentSession?.title ?? 'Default Session';
        final teamStats = attendanceService.getTeamStatistics();

        return Scaffold(
          backgroundColor: AppConstants.backgroundLight,
          appBar: AppBar(
            backgroundColor: AppConstants.cardBackground,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 16,
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 34,
                    height: 34,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.hexagon_rounded,
                      color: AppConstants.primaryNavy,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppConstants.primaryNavy,
                        ),
                      ),
                      Text(
                        AppConstants.appSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Reset Current Session to 0',
                onPressed: () => _confirmAndResetCurrentSession(context),
                icon: const Icon(
                  Icons.restart_alt_rounded,
                  color: AppConstants.primaryNavy,
                ),
              ),
              IconButton(
                tooltip: 'New Attendance Session',
                onPressed: () => _confirmAndCreateNewSession(context),
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: AppConstants.primaryNavy,
                ),
              ),
              IconButton(
                tooltip: 'Export Attendance CSV',
                onPressed: () => showExportBottomSheet(
                  context,
                  attendanceService: attendanceService,
                ),
                icon: const Icon(
                  Icons.ios_share_rounded,
                  color: AppConstants.primaryNavy,
                ),
              ),
              const SizedBox(width: 4),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppConstants.borderSubtle),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AttendanceCard(
                  totalMembers: attendanceService.totalMembers,
                  presentMembers: attendanceService.presentCount,
                  absentMembers: attendanceService.absentCount,
                  attendancePercentage: attendanceService.attendancePercentage,
                  sessionTitle: sessionTitle,
                  onScanTap: onNavigateToScanner,
                  onManualEntryTap: () => showManualEntrySheet(
                    context,
                    attendanceService: attendanceService,
                  ),
                  onExportTap: () => showExportBottomSheet(
                    context,
                    attendanceService: attendanceService,
                  ),
                ),
                const SizedBox(height: 22),
                TeamStatisticsSection(
                  teamStats: teamStats,
                  onTeamTap: (team) => onNavigateToMembers(team),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppConstants.cardBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppConstants.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppConstants.lightBlueSurface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.history_rounded,
                          color: AppConstants.primaryBlue,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Attendance Sessions & History',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppConstants.textPrimary,
                              ),
                            ),
                            Text(
                              '${attendanceService.sessions.length} saved session(s) • Offline SQLite storage',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppConstants.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: onNavigateToHistory,
                        child: const Text('View All'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


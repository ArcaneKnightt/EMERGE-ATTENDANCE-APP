import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/attendance.dart';
import '../models/member.dart';
import '../services/attendance_service.dart';
import '../utils/constants.dart';

class MemberDetailsScreen extends StatelessWidget {
  final Member member;
  final AttendanceService attendanceService;

  const MemberDetailsScreen({
    super.key,
    required this.member,
    required this.attendanceService,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: attendanceService,
      builder: (context, _) {
        final record = attendanceService.getMemberRecord(member.srn);
        final status = record?.status ?? AttendanceStatus.absent;
        final isPresent = status == AttendanceStatus.present;
        final teamColor = AppConstants.teamColor(member.team);
        final timeFormatter = DateFormat('dd MMM yyyy, hh:mm:ss a');

        return Scaffold(
          backgroundColor: AppConstants.backgroundLight,
          appBar: AppBar(
            backgroundColor: AppConstants.cardBackground,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: const Text(
              'Member Profile',
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                color: AppConstants.textPrimary,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppConstants.borderSubtle),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppConstants.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppConstants.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: isPresent
                            ? AppConstants.presentBg
                            : AppConstants.lightBlueSurface,
                        child: Text(
                          member.name.isNotEmpty
                              ? member.name[0].toUpperCase()
                              : 'M',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: isPresent
                                ? AppConstants.presentGreen
                                : AppConstants.primaryBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        member.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppConstants.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        member.srn,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.primaryBlue,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isPresent
                              ? AppConstants.presentBg
                              : AppConstants.absentBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isPresent
                                ? AppConstants.presentBorder
                                : AppConstants.absentBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPresent
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_outlined,
                              size: 16,
                              color: isPresent
                                  ? AppConstants.presentGreen
                                  : AppConstants.absentGrey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              status.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: isPresent
                                    ? AppConstants.presentGreen
                                    : AppConstants.absentGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Details Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppConstants.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppConstants.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MEMBER INFORMATION',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _DetailRow(
                        icon: Icons.badge_outlined,
                        label: 'SRN (College ID)',
                        value: member.srn,
                      ),
                      const Divider(height: 22),
                      _DetailRow(
                        icon: AppConstants.teamIcon(member.team),
                        label: 'Team / Cluster',
                        value: member.team,
                        valueColor: teamColor,
                      ),
                      const Divider(height: 22),
                      _DetailRow(
                        icon: Icons.work_outline_rounded,
                        label: 'Designation',
                        value: member.designation,
                      ),
                      const Divider(height: 22),
                      _DetailRow(
                        icon: Icons.school_outlined,
                        label: 'Branch / Department',
                        value: member.branch,
                      ),
                      const Divider(height: 22),
                      _DetailRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Semester',
                        value: member.semester,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Current Session Attendance Info & Manual Status Control
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppConstants.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppConstants.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ATTENDANCE (${attendanceService.currentSession?.title ?? 'Current Session'})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _DetailRow(
                        icon: Icons.access_time_rounded,
                        label: 'Marked Time',
                        value: (isPresent && record?.timestamp != null)
                            ? timeFormatter.format(record!.timestamp!)
                            : 'Not marked present',
                      ),
                      const Divider(height: 22),
                      _DetailRow(
                        icon: Icons.qr_code_rounded,
                        label: 'Marking Method',
                        value: isPresent
                            ? (record?.method.label ?? 'MANUAL')
                            : '-',
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Update Attendance Status',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: isPresent
                                  ? null
                                  : () async {
                                      await attendanceService
                                          .setMemberAttendanceStatus(
                                            srn: member.srn,
                                            status: AttendanceStatus.present,
                                            method: MarkingMethod.manual,
                                          );
                                    },
                              style: FilledButton.styleFrom(
                                backgroundColor: AppConstants.presentGreen,
                                disabledBackgroundColor: AppConstants.presentBg,
                                disabledForegroundColor:
                                    AppConstants.presentGreen,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Mark Present',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: !isPresent
                                  ? null
                                  : () async {
                                      await attendanceService
                                          .setMemberAttendanceStatus(
                                            srn: member.srn,
                                            status: AttendanceStatus.absent,
                                            method: MarkingMethod.manual,
                                          );
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppConstants.absentRed,
                                side: BorderSide(
                                  color: !isPresent
                                      ? AppConstants.borderSubtle
                                      : AppConstants.absentRed,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.person_off_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Mark Absent',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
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

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: AppConstants.textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: AppConstants.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppConstants.textPrimary,
          ),
        ),
      ],
    );
  }
}


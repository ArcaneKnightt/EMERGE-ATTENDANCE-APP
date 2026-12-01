import 'package:flutter/material.dart';
import '../utils/constants.dart';

class AttendanceCard extends StatelessWidget {
  final int totalMembers;
  final int presentMembers;
  final int absentMembers;
  final double attendancePercentage;
  final String sessionTitle;
  final VoidCallback onScanTap;
  final VoidCallback onManualEntryTap;
  final VoidCallback onExportTap;

  const AttendanceCard({
    super.key,
    required this.totalMembers,
    required this.presentMembers,
    required this.absentMembers,
    required this.attendancePercentage,
    required this.sessionTitle,
    required this.onScanTap,
    required this.onManualEntryTap,
    required this.onExportTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppConstants.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppConstants.borderSubtle, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppConstants.primaryNavy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppConstants.lightBlueSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppConstants.accentBlue.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event_available_rounded,
                          size: 15,
                          color: AppConstants.primaryBlue,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            sessionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppConstants.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: onExportTap,
                style: TextButton.styleFrom(
                  foregroundColor: AppConstants.primaryBlue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.download_rounded, size: 17),
                label: const Text(
                  'Export CSV',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'OVERALL ATTENDANCE',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppConstants.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${attendancePercentage.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: AppConstants.primaryNavy,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppConstants.backgroundLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppConstants.borderSubtle),
                ),
                child: Text(
                  '$presentMembers / $totalMembers Present',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: totalMembers == 0
                  ? 0
                  : (presentMembers / totalMembers).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppConstants.absentBg,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppConstants.presentGreen,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _StatMetricTile(
                  label: 'Total Members',
                  value: totalMembers.toString(),
                  valueColor: AppConstants.primaryNavy,
                  bgColor: AppConstants.backgroundLight,
                  borderColor: AppConstants.borderSubtle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatMetricTile(
                  label: 'Present',
                  value: presentMembers.toString(),
                  valueColor: AppConstants.presentGreen,
                  bgColor: AppConstants.presentBg.withValues(alpha: 0.55),
                  borderColor: AppConstants.presentBorder,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatMetricTile(
                  label: 'Absent',
                  value: absentMembers.toString(),
                  valueColor: AppConstants.absentRed,
                  bgColor: const Color(0xFFFEF2F2),
                  borderColor: const Color(0xFFFECACA),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                flex: 6,
                child: FilledButton.icon(
                  onPressed: onScanTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppConstants.primaryNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Scan Attendance',
                      maxLines: 1,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: OutlinedButton.icon(
                  onPressed: onManualEntryTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppConstants.primaryNavy,
                    side: const BorderSide(
                      color: AppConstants.primaryNavy,
                      width: 1.2,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Manual Entry',
                      maxLines: 1,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color bgColor;
  final Color borderColor;

  const _StatMetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.bgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppConstants.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}


import 'package:flutter/material.dart';
import '../models/attendance.dart';
import '../models/member.dart';
import '../utils/constants.dart';

class MemberCard extends StatelessWidget {
  final Member member;
  final AttendanceStatus status;
  final VoidCallback onTap;
  final ValueChanged<AttendanceStatus>? onStatusToggle;

  const MemberCard({
    super.key,
    required this.member,
    required this.status,
    required this.onTap,
    this.onStatusToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isPresent = status == AttendanceStatus.present;
    final teamColor = AppConstants.teamColor(member.team);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppConstants.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPresent
              ? AppConstants.presentBorder
              : AppConstants.borderSubtle,
          width: isPresent ? 1.3 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isPresent
                    ? AppConstants.presentBg
                    : AppConstants.lightBlueSurface,
                child: Text(
                  member.name.isNotEmpty ? member.name[0].toUpperCase() : 'M',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isPresent
                        ? AppConstants.presentGreen
                        : AppConstants.primaryBlue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppConstants.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      member.srn,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.primaryBlue,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _BadgeChip(
                          text: member.team,
                          textColor: teamColor,
                          bgColor: teamColor.withValues(alpha: 0.1),
                        ),
                        _BadgeChip(
                          text: member.branch,
                          textColor: AppConstants.textSecondary,
                          bgColor: AppConstants.backgroundLight,
                        ),
                        _BadgeChip(
                          text: member.semester,
                          textColor: AppConstants.textSecondary,
                          bgColor: AppConstants.backgroundLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: onStatusToggle != null
                        ? () => onStatusToggle!(
                            isPresent
                                ? AttendanceStatus.absent
                                : AttendanceStatus.present,
                          )
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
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
                                : Icons.radio_button_unchecked_rounded,
                            size: 14,
                            color: isPresent
                                ? AppConstants.presentGreen
                                : AppConstants.absentGrey,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            status.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isPresent
                                  ? AppConstants.presentGreen
                                  : AppConstants.absentGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (onStatusToggle != null) ...[
                    const SizedBox(height: 4),
                    const Text(
                      'Tap to toggle',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppConstants.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String text;
  final Color textColor;
  final Color bgColor;

  const _BadgeChip({
    required this.text,
    required this.textColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}


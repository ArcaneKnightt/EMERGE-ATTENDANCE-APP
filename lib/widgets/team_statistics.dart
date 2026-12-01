import 'package:flutter/material.dart';
import '../services/attendance_service.dart';
import '../utils/constants.dart';

class TeamStatisticsSection extends StatelessWidget {
  final List<TeamStats> teamStats;
  final ValueChanged<String>? onTeamTap;

  const TeamStatisticsSection({
    super.key,
    required this.teamStats,
    this.onTeamTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Icon(
                Icons.grid_view_rounded,
                size: 18,
                color: AppConstants.primaryNavy,
              ),
              SizedBox(width: 8),
              Text(
                'Team-wise Attendance',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppConstants.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: teamStats.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.28,
          ),
          itemBuilder: (context, index) {
            final stat = teamStats[index];
            final color = AppConstants.teamColor(stat.team);
            final icon = AppConstants.teamIcon(stat.team);

            return InkWell(
              onTap: onTeamTap != null ? () => onTeamTap!(stat.team) : null,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppConstants.cardBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppConstants.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(icon, size: 16, color: color),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            stat.team,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppConstants.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${stat.percentage.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: stat.present > 0
                                ? AppConstants.presentGreen
                                : AppConstants.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: stat.total == 0
                            ? 0
                            : (stat.present / stat.total).clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: AppConstants.absentBg,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MiniCount(
                          label: 'Total',
                          count: stat.total,
                          color: AppConstants.textPrimary,
                        ),
                        _MiniCount(
                          label: 'Present',
                          count: stat.present,
                          color: AppConstants.presentGreen,
                        ),
                        _MiniCount(
                          label: 'Absent',
                          count: stat.absent,
                          color: AppConstants.absentRed,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MiniCount extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _MiniCount({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: AppConstants.textSecondary,
          ),
        ),
      ],
    );
  }
}


import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/attendance.dart';
import '../services/attendance_service.dart';
import '../utils/constants.dart';
import '../widgets/export_bottom_sheet.dart';

class HistoryScreen extends StatefulWidget {
  final AttendanceService attendanceService;

  const HistoryScreen({super.key, required this.attendanceService});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<SessionSummary> _summaries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSummaries();
    widget.attendanceService.addListener(_loadSummaries);
  }

  @override
  void dispose() {
    widget.attendanceService.removeListener(_loadSummaries);
    super.dispose();
  }

  Future<void> _loadSummaries() async {
    if (!mounted) return;
    final list = await widget.attendanceService.getAllSessionSummaries();
    if (mounted) {
      setState(() {
        _summaries = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmAndCreateNewSession() async {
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
          'Create New Attendance Session?',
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
              'Creating a new session keeps all previous sessions intact and starts a fresh attendance sheet with all members marked ABSENT.',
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
            child: const Text('Start Session'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.attendanceService.startNewSession(controller.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('New session created and set as active.'),
            backgroundColor: AppConstants.primaryNavy,
          ),
        );
      }
    }
    controller.dispose();
  }

  void _openSessionDetailsModal(SessionSummary summary) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppConstants.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SessionDetailsBottomSheet(
        summary: summary,
        attendanceService: widget.attendanceService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('dd MMM yyyy • hh:mm a');

    return Scaffold(
      backgroundColor: AppConstants.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppConstants.cardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Attendance Sessions',
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                color: AppConstants.textPrimary,
              ),
            ),
            Text(
              'Manage active session or view past meetings',
              style: TextStyle(
                fontSize: 11.5,
                color: AppConstants.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _confirmAndCreateNewSession,
              style: FilledButton.styleFrom(
                backgroundColor: AppConstants.primaryNavy,
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'New Session',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppConstants.borderSubtle),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              itemCount: _summaries.length,
              itemBuilder: (context, index) {
                final item = _summaries[index];
                final isCurrent =
                    widget.attendanceService.currentSession?.id ==
                    item.session.id;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppConstants.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isCurrent
                          ? AppConstants.accentBlue
                          : AppConstants.borderSubtle,
                      width: isCurrent ? 1.6 : 1.0,
                    ),
                  ),
                  child: InkWell(
                    onTap: () => _openSessionDetailsModal(item),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.session.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppConstants.textPrimary,
                                  ),
                                ),
                              ),
                              if (isCurrent)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppConstants.lightBlueSurface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppConstants.accentBlue.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: const Text(
                                    'ACTIVE SESSION',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppConstants.primaryBlue,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Created: ${dateFormatter.format(item.session.createdAt)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppConstants.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _SessionStatPill(
                                      label: 'Total',
                                      value: '${item.totalMembers}',
                                      color: AppConstants.primaryNavy,
                                    ),
                                    _SessionStatPill(
                                      label: 'Present',
                                      value: '${item.presentCount}',
                                      color: AppConstants.presentGreen,
                                    ),
                                    _SessionStatPill(
                                      label: 'Absent',
                                      value: '${item.absentCount}',
                                      color: AppConstants.absentRed,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${item.percentage.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppConstants.primaryNavy,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: () => _openSessionDetailsModal(item),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 17,
                                ),
                                label: const Text('View Attendance'),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => showExportBottomSheet(
                                      context,
                                      attendanceService:
                                          widget.attendanceService,
                                      targetSession: item.session,
                                    ),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.download_rounded,
                                      size: 17,
                                    ),
                                    label: const Text('Export CSV'),
                                  ),
                                  if (!isCurrent) ...[
                                    const SizedBox(width: 4),
                                    OutlinedButton(
                                      onPressed: () async {
                                        await widget.attendanceService
                                            .switchSession(item.session.id!);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Switched active session to "${item.session.title}"',
                                              ),
                                              backgroundColor:
                                                  AppConstants.primaryNavy,
                                            ),
                                          );
                                        }
                                      },
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                      ),
                                      child: const Text('Make Active'),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _SessionStatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SessionStatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppConstants.backgroundLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppConstants.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppConstants.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionDetailsBottomSheet extends StatelessWidget {
  final SessionSummary summary;
  final AttendanceService attendanceService;

  const _SessionDetailsBottomSheet({
    required this.summary,
    required this.attendanceService,
  });

  @override
  Widget build(BuildContext context) {
    final members = attendanceService.members;
    final timeFormatter = DateFormat('hh:mm a');

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.session.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppConstants.textPrimary,
                          ),
                        ),
                        Text(
                          'Present: ${summary.presentCount} • Absent: ${summary.absentCount} (${summary.percentage.toStringAsFixed(1)}%)',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppConstants.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Divider(height: 20),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: members.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final member = members[index];
                    final record = summary.records[member.srn];
                    final isPresent =
                        record?.status == AttendanceStatus.present;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        member.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        '${member.srn} • ${member.team}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isPresent
                                  ? AppConstants.presentBg
                                  : AppConstants.absentBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isPresent ? 'PRESENT' : 'ABSENT',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isPresent
                                    ? AppConstants.presentGreen
                                    : AppConstants.absentGrey,
                              ),
                            ),
                          ),
                          if (isPresent && record?.timestamp != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                '${timeFormatter.format(record!.timestamp!)} (${record.method.label})',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppConstants.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}


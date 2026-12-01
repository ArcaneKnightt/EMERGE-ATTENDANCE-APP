import 'package:flutter/material.dart';
import '../models/attendance_session.dart';
import '../services/attendance_service.dart';
import '../services/export_service.dart';
import '../utils/constants.dart';

Future<void> showExportBottomSheet(
  BuildContext context, {
  required AttendanceService attendanceService,
  AttendanceSession? targetSession,
}) async {
  final session = targetSession ?? attendanceService.currentSession;
  if (session == null) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppConstants.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _ExportSheetContent(
      attendanceService: attendanceService,
      session: session,
    ),
  );
}

class _ExportSheetContent extends StatefulWidget {
  final AttendanceService attendanceService;
  final AttendanceSession session;

  const _ExportSheetContent({
    required this.attendanceService,
    required this.session,
  });

  @override
  State<_ExportSheetContent> createState() => _ExportSheetContentState();
}

class _ExportSheetContentState extends State<_ExportSheetContent> {
  ExportFilterType _selectedFilter = ExportFilterType.all;
  String _selectedTeam = AppConstants.teams.first;
  bool _isExporting = false;

  Future<void> _handleExport() async {
    setState(() => _isExporting = true);
    try {
      final exportService = ExportService();
      final summaries = await widget.attendanceService.getAllSessionSummaries();
      final match = summaries.where((s) => s.session.id == widget.session.id);
      final attendanceMap = match.isNotEmpty
          ? match.first.records
          : widget.attendanceService.currentAttendance;

      await exportService.exportAndShareCsv(
        session: widget.session,
        members: widget.attendanceService.members,
        attendanceMap: attendanceMap,
        filterType: _selectedFilter,
        teamFilter: _selectedFilter == ExportFilterType.byTeam
            ? _selectedTeam
            : null,
      );

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export CSV: $e'),
            backgroundColor: AppConstants.absentRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.file_download_outlined,
                color: AppConstants.primaryNavy,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Export Attendance (CSV)',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppConstants.textPrimary,
                      ),
                    ),
                    Text(
                      widget.session.title,
                      style: const TextStyle(
                        fontSize: 12.5,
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
          const Divider(height: 24),
          const Text(
            'Select Export Type',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppConstants.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          _buildOptionTile(
            title: 'Complete Attendance',
            subtitle: 'All 52 members with present/absent status & timestamps',
            value: ExportFilterType.all,
            icon: Icons.list_alt_rounded,
          ),
          _buildOptionTile(
            title: 'Only Present Members',
            subtitle: 'Export only members marked PRESENT in this session',
            value: ExportFilterType.presentOnly,
            icon: Icons.check_circle_outline_rounded,
          ),
          _buildOptionTile(
            title: 'Only Absent Members',
            subtitle: 'Export only members marked ABSENT in this session',
            value: ExportFilterType.absentOnly,
            icon: Icons.person_off_outlined,
          ),
          _buildOptionTile(
            title: 'Team-wise Attendance',
            subtitle: 'Export attendance for a specific CNEST team',
            value: ExportFilterType.byTeam,
            icon: Icons.groups_outlined,
          ),
          if (_selectedFilter == ExportFilterType.byTeam) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _selectedTeam,
              decoration: InputDecoration(
                labelText: 'Select Team',
                filled: true,
                fillColor: AppConstants.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              items: AppConstants.teams
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedTeam = val);
              },
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isExporting ? null : _handleExport,
              style: FilledButton.styleFrom(
                backgroundColor: AppConstants.primaryNavy,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _isExporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.share_rounded, size: 19),
              label: Text(
                _isExporting ? 'Generating CSV...' : 'Export & Share CSV',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required String title,
    required String subtitle,
    required ExportFilterType value,
    required IconData icon,
  }) {
    final isSelected = _selectedFilter == value;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? AppConstants.lightBlueSurface
            : AppConstants.backgroundLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? AppConstants.accentBlue
              : AppConstants.borderSubtle,
          width: isSelected ? 1.4 : 1.0,
        ),
      ),
      child: ListTile(
        onTap: () => setState(() => _selectedFilter = value),
        leading: Icon(
          isSelected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: isSelected
              ? AppConstants.primaryNavy
              : AppConstants.textSecondary,
        ),
        title: Row(
          children: [
            Icon(icon, size: 18, color: AppConstants.primaryNavy),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppConstants.textPrimary,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppConstants.textSecondary,
          ),
        ),
        dense: true,
      ),
    );
  }
}

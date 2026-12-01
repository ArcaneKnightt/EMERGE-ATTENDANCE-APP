import 'package:flutter/material.dart';
import '../models/attendance.dart';
import '../models/member.dart';
import '../services/attendance_service.dart';
import '../utils/constants.dart';
import '../widgets/manual_entry_sheet.dart';
import '../widgets/member_card.dart';
import 'member_details_screen.dart';

enum StatusFilter { all, present, absent }

class MembersScreen extends StatefulWidget {
  final AttendanceService attendanceService;
  final String? initialTeamFilter;

  const MembersScreen({
    super.key,
    required this.attendanceService,
    this.initialTeamFilter,
  });

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedTeam = 'ALL';
  StatusFilter _statusFilter = StatusFilter.all;
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialTeamFilter != null &&
        widget.initialTeamFilter!.isNotEmpty) {
      _selectedTeam = widget.initialTeamFilter!.toUpperCase();
    }
  }

  @override
  void didUpdateWidget(covariant MembersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTeamFilter != oldWidget.initialTeamFilter &&
        widget.initialTeamFilter != null &&
        widget.initialTeamFilter!.isNotEmpty) {
      setState(() {
        _selectedTeam = widget.initialTeamFilter!.toUpperCase();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Member> _getFilteredMembers() {
    final q = _searchQuery.trim().toUpperCase();
    final filtered = widget.attendanceService.members.where((m) {
      if (_selectedTeam != 'ALL' && m.team.toUpperCase() != _selectedTeam) {
        return false;
      }
      final status = widget.attendanceService.getMemberStatus(m.srn);
      if (_statusFilter == StatusFilter.present &&
          status != AttendanceStatus.present) {
        return false;
      }
      if (_statusFilter == StatusFilter.absent &&
          status != AttendanceStatus.absent) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchesName = m.name.toUpperCase().contains(q);
        final matchesSrn = m.srn.toUpperCase().contains(q);
        final matchesBranch = m.branch.toUpperCase().contains(q);
        if (!matchesName && !matchesSrn && !matchesBranch) {
          return false;
        }
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return _sortAscending ? cmp : -cmp;
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.attendanceService,
      builder: (context, _) {
        final filteredMembers = _getFilteredMembers();
        final teamsList = ['ALL', ...AppConstants.teams];

        return Scaffold(
          backgroundColor: AppConstants.backgroundLight,
          appBar: AppBar(
            backgroundColor: AppConstants.cardBackground,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Member Directory',
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: AppConstants.textPrimary,
                  ),
                ),
                Text(
                  'Showing ${filteredMembers.length} of ${widget.attendanceService.totalMembers} members',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppConstants.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _sortAscending ? 'Sort A → Z' : 'Sort Z → A',
                onPressed: () {
                  setState(() => _sortAscending = !_sortAscending);
                },
                icon: const Icon(
                  Icons.sort_by_alpha_rounded,
                  color: AppConstants.primaryNavy,
                ),
              ),
              IconButton(
                tooltip: 'Manual SRN Entry',
                onPressed: () => showManualEntrySheet(
                  context,
                  attendanceService: widget.attendanceService,
                ),
                icon: const Icon(
                  Icons.person_add_alt_1_outlined,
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
          body: Column(
            children: [
              // Search & Filter Controls
              Container(
                color: AppConstants.cardBackground,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by member name, SRN, or branch...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 19),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        isDense: true,
                        filled: true,
                        fillColor: AppConstants.backgroundLight,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppConstants.borderSubtle,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppConstants.borderSubtle,
                          ),
                        ),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 10),
                    // Status Filter Chips
                    Row(
                      children: [
                        _StatusFilterChip(
                          label:
                              'All (${widget.attendanceService.totalMembers})',
                          selected: _statusFilter == StatusFilter.all,
                          onSelected: () =>
                              setState(() => _statusFilter = StatusFilter.all),
                        ),
                        const SizedBox(width: 8),
                        _StatusFilterChip(
                          label:
                              'Present (${widget.attendanceService.presentCount})',
                          selected: _statusFilter == StatusFilter.present,
                          activeColor: AppConstants.presentGreen,
                          onSelected: () => setState(
                            () => _statusFilter = StatusFilter.present,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusFilterChip(
                          label:
                              'Absent (${widget.attendanceService.absentCount})',
                          selected: _statusFilter == StatusFilter.absent,
                          activeColor: AppConstants.absentRed,
                          onSelected: () => setState(
                            () => _statusFilter = StatusFilter.absent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Team Filter Horizontal List
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: teamsList.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final team = teamsList[index];
                          final isSelected = _selectedTeam == team;
                          return ChoiceChip(
                            label: Text(team),
                            selected: isSelected,
                            showCheckmark: false,
                            selectedColor: AppConstants.primaryNavy,
                            backgroundColor: AppConstants.backgroundLight,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : AppConstants.textSecondary,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              setState(() => _selectedTeam = team);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: AppConstants.borderSubtle),
              // Members List
              Expanded(
                child: filteredMembers.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                size: 48,
                                color: AppConstants.textMuted,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No matching members found',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppConstants.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Try clearing your search query or changing the team/status filters.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppConstants.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _selectedTeam = 'ALL';
                                    _statusFilter = StatusFilter.all;
                                  });
                                },
                                child: const Text('Reset Filters'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: filteredMembers.length,
                        itemBuilder: (context, index) {
                          final member = filteredMembers[index];
                          final status = widget.attendanceService
                              .getMemberStatus(member.srn);

                          return MemberCard(
                            member: member,
                            status: status,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MemberDetailsScreen(
                                    member: member,
                                    attendanceService: widget.attendanceService,
                                  ),
                                ),
                              );
                            },
                            onStatusToggle: (newStatus) async {
                              await widget.attendanceService
                                  .setMemberAttendanceStatus(
                                    srn: member.srn,
                                    status: newStatus,
                                    method: MarkingMethod.manual,
                                  );
                            },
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

class _StatusFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onSelected;

  const _StatusFilterChip({
    required this.label,
    required this.selected,
    this.activeColor = AppConstants.primaryNavy,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onSelected,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? activeColor.withValues(alpha: 0.12)
                : AppConstants.backgroundLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? activeColor : AppConstants.borderSubtle,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? activeColor : AppConstants.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}


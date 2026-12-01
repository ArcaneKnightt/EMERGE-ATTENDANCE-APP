import 'package:flutter/material.dart';
import '../models/attendance.dart';
import '../models/member.dart';
import '../services/attendance_service.dart';
import '../utils/constants.dart';

Future<void> showManualEntrySheet(
  BuildContext context, {
  required AttendanceService attendanceService,
  String? initialSrn,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppConstants.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _ManualEntryContent(
      attendanceService: attendanceService,
      initialSrn: initialSrn,
    ),
  );
}

class _ManualEntryContent extends StatefulWidget {
  final AttendanceService attendanceService;
  final String? initialSrn;

  const _ManualEntryContent({
    required this.attendanceService,
    this.initialSrn,
  });

  @override
  State<_ManualEntryContent> createState() => _ManualEntryContentState();
}

class _ManualEntryContentState extends State<_ManualEntryContent> {
  late final TextEditingController _controller;
  String _query = '';
  String? _feedbackMessage;
  bool _feedbackIsError = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialSrn ?? '');
    _query = _controller.text.trim();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _markMemberPresent(Member member) async {
    final outcome = await widget.attendanceService.markPresentBySrn(
      member.srn,
      method: MarkingMethod.manual,
    );

    if (!mounted) return;
    setState(() {
      _feedbackMessage = outcome.message;
      _feedbackIsError = outcome.type == ScanResultType.notFound;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.attendanceService,
      builder: (context, _) {
        final q = _query.trim().toUpperCase();
        final matches = q.isEmpty
            ? <Member>[]
            : widget.attendanceService.members.where((m) {
                return m.srn.toUpperCase().contains(q) ||
                    m.name.toUpperCase().contains(q);
              }).toList();

        return Padding(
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
                    Icons.keyboard_alt_outlined,
                    color: AppConstants.primaryNavy,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manual SRN Entry',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppConstants.textPrimary,
                          ),
                        ),
                        Text(
                          'Search by full or partial SRN (case-insensitive)',
                          style: TextStyle(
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
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Enter SRN (e.g. 02FE23BCS136 or 02FE25...)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _controller.clear();
                            setState(() {
                              _query = '';
                              _feedbackMessage = null;
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppConstants.backgroundLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.borderSubtle,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.primaryNavy,
                      width: 1.5,
                    ),
                  ),
                ),
                onChanged: (val) {
                  setState(() {
                    _query = val;
                    _feedbackMessage = null;
                  });
                },
              ),
              if (_feedbackMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _feedbackIsError
                        ? const Color(0xFFFEF2F2)
                        : AppConstants.presentBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _feedbackIsError
                          ? const Color(0xFFFECACA)
                          : AppConstants.presentBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _feedbackIsError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_rounded,
                        size: 18,
                        color: _feedbackIsError
                            ? AppConstants.absentRed
                            : AppConstants.presentGreen,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _feedbackMessage!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _feedbackIsError
                                ? AppConstants.absentRed
                                : AppConstants.presentGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              if (q.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppConstants.backgroundLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppConstants.borderSubtle),
                  ),
                  child: const Text(
                    'Start typing an SRN (such as 02FE24 or BCS) to view matching CNEST members and mark them present.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppConstants.textSecondary,
                    ),
                  ),
                )
              else if (matches.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person_search_rounded,
                        color: AppConstants.absentRed,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No CNEST member found matching "$q". Unknown SRNs cannot be added.',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.absentRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final member = matches[index];
                      final status = widget.attendanceService.getMemberStatus(
                        member.srn,
                      );
                      final isPresent = status == AttendanceStatus.present;

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppConstants.backgroundLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isPresent
                                ? AppConstants.presentBorder
                                : AppConstants.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    member.name,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppConstants.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${member.srn} • ${member.team} (${member.branch})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppConstants.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isPresent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppConstants.presentBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppConstants.presentBorder,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 15,
                                      color: AppConstants.presentGreen,
                                    ),
                                    SizedBox(width: 5),
                                    Text(
                                      'PRESENT',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppConstants.presentGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              FilledButton(
                                onPressed: () => _markMemberPresent(member),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppConstants.primaryNavy,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text(
                                  'Mark Present',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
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


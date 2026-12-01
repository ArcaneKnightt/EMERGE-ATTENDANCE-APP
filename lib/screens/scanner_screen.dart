import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/attendance.dart';
import '../models/member.dart';
import '../services/attendance_service.dart';
import '../utils/constants.dart';
import '../widgets/manual_entry_sheet.dart';

class ScannerScreen extends StatefulWidget {
  final AttendanceService attendanceService;
  final VoidCallback onCloseScanner;

  const ScannerScreen({
    super.key,
    required this.attendanceService,
    required this.onCloseScanner,
  });

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late final MobileScannerController _scannerController;
  ScanOutcome? _lastOutcome;
  String? _lastScannedCode;
  DateTime? _lastScanTime;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 400,
      facing: CameraFacing.back,
      formats: const <BarcodeFormat>[], // Auto-detect all 1D and 2D formats
    );
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isProcessing) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue ?? barcode.displayValue;
      if (raw == null || raw.trim().isEmpty) continue;

      final normalized = Member.normalizeSrn(raw);
      if (normalized.isEmpty) continue;

      final now = DateTime.now();
      // Prevent multiple rapid scans of the same barcode within 2.5 seconds
      if (_lastScannedCode == normalized &&
          _lastScanTime != null &&
          now.difference(_lastScanTime!) < const Duration(milliseconds: 2500)) {
        return;
      }

      _isProcessing = true;
      _lastScannedCode = normalized;
      _lastScanTime = now;

      try {
        HapticFeedback.mediumImpact();
        final outcome = await widget.attendanceService.markPresentBySrn(
          normalized,
          method: MarkingMethod.barcode,
        );
        if (mounted) {
          setState(() {
            _lastOutcome = outcome;
          });
        }
      } finally {
        _isProcessing = false;
      }
      break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.attendanceService,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: AppConstants.primaryNavy,
            foregroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              tooltip: 'Close Scanner',
              icon: const Icon(Icons.close_rounded),
              onPressed: widget.onCloseScanner,
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Scan College ID Barcode',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Present: ${widget.attendanceService.presentCount} / ${widget.attendanceService.totalMembers}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFCBD5E1),
                  ),
                ),
              ],
            ),
            actions: [
              ValueListenableBuilder<MobileScannerState>(
                valueListenable: _scannerController,
                builder: (context, state, _) {
                  final torchOn = state.torchState == TorchState.on;
                  return IconButton(
                    tooltip: 'Toggle Flashlight',
                    onPressed: state.isInitialized && state.isRunning
                        ? () => _scannerController.toggleTorch()
                        : null,
                    icon: Icon(
                      torchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      color: torchOn ? Colors.amber : Colors.white,
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Switch Camera',
                onPressed: () => _scannerController.switchCamera(),
                icon: const Icon(Icons.cameraswitch_outlined),
              ),
              TextButton.icon(
                onPressed: () => showManualEntrySheet(
                  context,
                  attendanceService: widget.attendanceService,
                ),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                label: const Text(
                  'Manual',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Stack(
            children: [
              MobileScanner(
                controller: _scannerController,
                onDetect: _onBarcodeDetected,
                tapToFocus: true,
                errorBuilder: (context, error) {
                  return _ScannerPermissionOrErrorView(
                    error: error,
                    onManualEntry: () => showManualEntrySheet(
                      context,
                      attendanceService: widget.attendanceService,
                    ),
                    onRetry: () => _scannerController.start(),
                  );
                },
              ),
              // Scanning Frame Overlay
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: 290,
                    height: 170,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white, width: 2.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Align 1D Barcode / SRN inside frame',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 18),
                          color: AppConstants.presentGreen.withValues(
                            alpha: 0.85,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
              // Bottom Live Status & Confirmation Panel
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
                  decoration: const BoxDecoration(
                    color: AppConstants.cardBackground,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_lastOutcome != null) ...[
                        _ScanResultBanner(outcome: _lastOutcome!),
                        const SizedBox(height: 14),
                      ] else ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppConstants.backgroundLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppConstants.borderSubtle,
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.center_focus_strong_rounded,
                                color: AppConstants.primaryBlue,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Ready to scan. Point camera at a member\'s college ID barcode to mark them PRESENT automatically.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppConstants.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: widget.onCloseScanner,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppConstants.textPrimary,
                                side: const BorderSide(
                                  color: AppConstants.borderSubtle,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.close_rounded, size: 18),
                              label: const Text(
                                'Close Scanner',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => showManualEntrySheet(
                                context,
                                attendanceService: widget.attendanceService,
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppConstants.primaryNavy,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.keyboard_alt_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Manual SRN Entry',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScanResultBanner extends StatelessWidget {
  final ScanOutcome outcome;

  const _ScanResultBanner({required this.outcome});

  @override
  Widget build(BuildContext context) {
    final isSuccess = outcome.type == ScanResultType.markedPresent;
    final isDuplicate = outcome.type == ScanResultType.alreadyPresent;

    final Color bgColor = isSuccess
        ? AppConstants.presentBg
        : (isDuplicate ? AppConstants.warningBg : const Color(0xFFFEF2F2));
    final Color borderColor = isSuccess
        ? AppConstants.presentBorder
        : (isDuplicate ? const Color(0xFFFCD34D) : const Color(0xFFFECACA));
    final Color accentColor = isSuccess
        ? AppConstants.presentGreen
        : (isDuplicate ? AppConstants.warningAmber : AppConstants.absentRed);
    final IconData icon = isSuccess
        ? Icons.check_circle_rounded
        : (isDuplicate ? Icons.info_rounded : Icons.error_rounded);

    final member = outcome.member;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSuccess
                      ? 'Attendance Marked: PRESENT'
                      : (isDuplicate
                            ? 'Already Marked Present'
                            : 'Member Not Found'),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
              if (member != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'PRESENT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (member != null) ...[
            Text(
              member.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppConstants.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'SRN: ${member.srn}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.primaryNavy,
                  ),
                ),
                Text(
                  'Team: ${member.team}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.textSecondary,
                  ),
                ),
                Text(
                  '${member.branch} (${member.semester})',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppConstants.textSecondary,
                  ),
                ),
              ],
            ),
          ] else ...[
            Text(
              outcome.message,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppConstants.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScannerPermissionOrErrorView extends StatelessWidget {
  final MobileScannerException error;
  final VoidCallback onManualEntry;
  final VoidCallback onRetry;

  const _ScannerPermissionOrErrorView({
    required this.error,
    required this.onManualEntry,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isPermissionDenied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;

    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.all(28),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPermissionDenied
                  ? Icons.no_photography_outlined
                  : Icons.videocam_off_outlined,
              size: 40,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isPermissionDenied
                ? 'Camera Permission Required'
                : 'Camera Unavailable',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isPermissionDenied
                ? 'To scan college ID barcodes, please grant Camera access in Android Settings. You can still mark attendance using Manual SRN Entry at any time.'
                : 'Unable to initialize camera (${error.errorCode.message}). You can use Manual SRN Entry below.',
            style: const TextStyle(
              fontSize: 13.5,
              color: Color(0xFFCBD5E1),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  isPermissionDenied ? 'Grant / Retry Camera' : 'Retry Camera',
                ),
              ),
              FilledButton.icon(
                onPressed: onManualEntry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppConstants.accentBlue,
                ),
                icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                label: const Text('Manual SRN Entry'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


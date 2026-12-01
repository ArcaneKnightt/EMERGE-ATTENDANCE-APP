enum AttendanceStatus {
  present,
  absent;

  String get label => this == AttendanceStatus.present ? 'PRESENT' : 'ABSENT';

  static AttendanceStatus fromString(String? value) {
    if (value?.toUpperCase().trim() == 'PRESENT') {
      return AttendanceStatus.present;
    }
    return AttendanceStatus.absent;
  }
}

enum MarkingMethod {
  barcode,
  manual,
  none;

  String get label {
    switch (this) {
      case MarkingMethod.barcode:
        return 'BARCODE';
      case MarkingMethod.manual:
        return 'MANUAL';
      case MarkingMethod.none:
        return '-';
    }
  }

  static MarkingMethod fromString(String? value) {
    final normalized = value?.toUpperCase().trim() ?? '';
    if (normalized == 'BARCODE') return MarkingMethod.barcode;
    if (normalized == 'MANUAL') return MarkingMethod.manual;
    return MarkingMethod.none;
  }
}

class AttendanceRecord {
  final int? id;
  final int sessionId;
  final String srn;
  final AttendanceStatus status;
  final DateTime? timestamp;
  final MarkingMethod method;

  const AttendanceRecord({
    this.id,
    required this.sessionId,
    required this.srn,
    required this.status,
    this.timestamp,
    this.method = MarkingMethod.none,
  });

  bool get isPresent => status == AttendanceStatus.present;

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    final rawTs = map['timestamp']?.toString();
    return AttendanceRecord(
      id: map['id'] as int?,
      sessionId: map['session_id'] as int,
      srn: (map['srn'] ?? '').toString().trim().toUpperCase(),
      status: AttendanceStatus.fromString(map['status']?.toString()),
      timestamp: (rawTs != null && rawTs.isNotEmpty)
          ? DateTime.tryParse(rawTs)
          : null,
      method: MarkingMethod.fromString(map['method']?.toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'session_id': sessionId,
      'srn': srn,
      'status': status.label,
      'timestamp': timestamp?.toIso8601String(),
      'method': method.label,
    };
  }
}


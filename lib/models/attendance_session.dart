class AttendanceSession {
  final int? id;
  final String title;
  final DateTime createdAt;
  final bool isActive;

  const AttendanceSession({
    this.id,
    required this.title,
    required this.createdAt,
    this.isActive = false,
  });

  factory AttendanceSession.fromMap(Map<String, dynamic> map) {
    return AttendanceSession(
      id: map['id'] as int?,
      title: (map['title'] ?? 'Attendance Session').toString(),
      createdAt:
          DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
      isActive: (map['is_active'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }
}


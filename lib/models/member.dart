class Member {
  final String srn;
  final String name;
  final String team;
  final String semester;
  final String branch;
  final String designation;

  const Member({
    required this.srn,
    required this.name,
    required this.team,
    required this.semester,
    required this.branch,
    required this.designation,
  });

  static String normalizeSrn(String raw) {
    return raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  }

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      srn: normalizeSrn((map['srn'] ?? '').toString()),
      name: (map['name'] ?? '').toString().trim(),
      team: (map['team'] ?? '').toString().trim().toUpperCase(),
      semester: (map['semester'] ?? '').toString().trim(),
      branch: (map['branch'] ?? '').toString().trim(),
      designation: (map['designation'] ?? 'Member').toString().trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'srn': srn,
      'name': name,
      'team': team,
      'semester': semester,
      'branch': branch,
      'designation': designation,
    };
  }
}


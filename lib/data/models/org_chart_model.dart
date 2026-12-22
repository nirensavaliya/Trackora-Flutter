class OrgNode {
  final String id;
  final String? reportingManagerId;
  final String employeeCode;
  final String name;
  final String? avatar;
  final String status;
  final String? designation;
  final String? branch;
  final String? department;
  final List<OrgNode> children;

  const OrgNode({
    required this.id,
    this.reportingManagerId,
    required this.employeeCode,
    required this.name,
    this.avatar,
    required this.status,
    this.designation,
    this.branch,
    this.department,
    this.children = const [],
  });

  factory OrgNode.fromJson(Map<String, dynamic> json) {
    return OrgNode(
      id: json['id']?.toString() ?? '',
      reportingManagerId: json['reportingManagerId']?.toString(),
      employeeCode: json['employeeCode']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString(),
      status: json['status']?.toString() ?? '',
      designation: json['designation']?.toString(),
      branch: json['branch']?.toString(),
      department: json['department']?.toString(),
      children: (json['children'] as List? ?? [])
          .whereType<Map>()
          .map((e) => OrgNode.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  /// direct + indirect sabhi reports
  int get totalReports =>
      children.fold(0, (sum, child) => sum + 1 + child.totalReports);

  /// "Director · Management"
  String get subtitle => [designation, department]
      .where((e) => e != null && e.trim().isNotEmpty)
      .join(' · ');

  String get initials {
    final parts =
    name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return '$first$last'.toUpperCase();
  }
}
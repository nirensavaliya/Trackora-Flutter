// lib/data/models/muster_model.dart

class MusterDay {
  final String date; // yyyy-MM-dd
  final String code;
  final int lateByMinutes;
  final int overtimeMinutes;
  final bool isLateMark;
  final bool isManuallyEdited;

  const MusterDay({
    required this.date,
    this.code = '',
    this.lateByMinutes = 0,
    this.overtimeMinutes = 0,
    this.isLateMark = false,
    this.isManuallyEdited = false,
  });

  factory MusterDay.fromJson(Map<String, dynamic> json) => MusterDay(
    date: json['date']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    lateByMinutes: (json['lateByMinutes'] as num?)?.toInt() ?? 0,
    overtimeMinutes: (json['overtimeMinutes'] as num?)?.toInt() ?? 0,
    isLateMark: json['isLateMark'] == true,
    isManuallyEdited: json['isManuallyEdited'] == true,
  );
}

class MusterEmployee {
  final String id;
  final String employeeCode;
  final String name;
  final String? branchId;
  final String? branchName;
  final String? departmentId;
  final String? departmentName;
  final Map<String, MusterDay> days;
  final Map<String, dynamic> totals;

  const MusterEmployee({
    required this.id,
    required this.employeeCode,
    required this.name,
    this.branchId,
    this.branchName,
    this.departmentId,
    this.departmentName,
    required this.days,
    required this.totals,
  });

  num total(String key) => (totals[key] as num?) ?? 0;

  factory MusterEmployee.fromJson(Map<String, dynamic> json) {
    final emp = Map<String, dynamic>.from(json['employee'] ?? {});
    final branch = emp['branch'] as Map?;
    final department = emp['department'] as Map?; // null ho sakta hai
    final days = <String, MusterDay>{};

    for (final raw in (json['days'] as List? ?? [])) {
      final day = MusterDay.fromJson(Map<String, dynamic>.from(raw));
      days[day.date] = day;
    }

    return MusterEmployee(
      id: emp['id']?.toString() ?? '',
      employeeCode: emp['employeeCode']?.toString() ?? '',
      name: emp['name']?.toString() ?? '',
      branchId: branch?['id']?.toString(),
      branchName: branch?['name']?.toString(),
      departmentId: department?['id']?.toString(),
      departmentName: department?['name']?.toString(),
      days: days,
      totals: Map<String, dynamic>.from(json['totals'] ?? {}),
    );
  }
}
/// `api` wali value server ko jaati hai, `label` screen par dikhta hai.
enum LatePenalty {
  none('NONE', 'No penalty'),
  halfDay('HALF_DAY', 'Half day'),
  fullDay('FULL_DAY', 'Full day');

  const LatePenalty(this.api, this.label);
  final String api;
  final String label;

  static LatePenalty fromApi(String? value) =>
      values.firstWhere((e) => e.api == value, orElse: () => halfDay);
}

enum MissedPunch {
  absent('ABSENT', 'Absent'),
  halfDay('HALF_DAY', 'Half day'),
  presentPending('PRESENT_PENDING', 'Present, pending regularization');

  const MissedPunch(this.api, this.label);
  final String api;
  final String label;

  static MissedPunch fromApi(String? value) =>
      values.firstWhere((e) => e.api == value, orElse: () => presentPending);
}

enum FullDayBasis {
  gross('GROSS', 'Gross (in to out)'),
  net('NET', 'Net (in to out minus break)');

  const FullDayBasis(this.api, this.label);
  final String api;
  final String label;

  static FullDayBasis fromApi(String? value) =>
      values.firstWhere((e) => e.api == value, orElse: () => gross);
}

class AttendancePolicy {
  final String id;
  final String name;
  final int lateMarksAllowed;
  final LatePenalty lateMarkPenalty;
  final bool earlyGoingCountsAsLate;
  final bool absentIfNoPunch;
  final MissedPunch missedPunchAs;
  final bool sandwichWeeklyOff;
  final int overtimeAfterMinutes;
  final int minOvertimeMinutes;
  final FullDayBasis fullDayBasis;
  final bool isDefault;
  final int branchCount;
  final int employeeCount;

  const AttendancePolicy({
    required this.id,
    required this.name,
    required this.lateMarksAllowed,
    required this.lateMarkPenalty,
    required this.earlyGoingCountsAsLate,
    required this.absentIfNoPunch,
    required this.missedPunchAs,
    required this.sandwichWeeklyOff,
    required this.overtimeAfterMinutes,
    required this.minOvertimeMinutes,
    required this.fullDayBasis,
    required this.isDefault,
    this.branchCount = 0,
    this.employeeCount = 0,
  });

  factory AttendancePolicy.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v as num?)?.toInt() ?? 0;
    final count = json['_count'] as Map?;

    return AttendancePolicy(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      lateMarksAllowed: toInt(json['lateMarksAllowed']),
      lateMarkPenalty: LatePenalty.fromApi(json['lateMarkPenalty']),
      earlyGoingCountsAsLate: json['earlyGoingCountsAsLate'] == true,
      absentIfNoPunch: json['absentIfNoPunch'] == true,
      missedPunchAs: MissedPunch.fromApi(json['missedPunchAs']),
      sandwichWeeklyOff: json['sandwichWeeklyOff'] == true,
      overtimeAfterMinutes: toInt(json['overtimeAfterMinutes']),
      minOvertimeMinutes: toInt(json['minOvertimeMinutes']),
      fullDayBasis: FullDayBasis.fromApi(json['fullDayBasis']),
      isDefault: json['isDefault'] == true,
      branchCount: toInt(count?['branches']),
      employeeCount: toInt(count?['employees']),
    );
  }

  String get lateText {
    if (lateMarkPenalty == LatePenalty.none) return 'No penalty';
    final n = lateMarksAllowed;
    final suffix = (n % 100 >= 11 && n % 100 <= 13)
        ? 'th'
        : switch (n % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
    return 'Every $n$suffix late → ${lateMarkPenalty.label.toLowerCase()}';
  }

  String get overtimeText =>
      'After ${overtimeAfterMinutes}m, min ${minOvertimeMinutes}m';

  String get otherText {
    final parts = [
      if (earlyGoingCountsAsLate) 'Early going = late',
      if (sandwichWeeklyOff) 'Sandwich',
      if (fullDayBasis == FullDayBasis.net) 'Net hours',
    ];
    return parts.isEmpty ? '—' : parts.join(', ');
  }
}

class PolicyBranchOption {
  const PolicyBranchOption({
    required this.id,
    required this.name,
    this.attendancePolicyId,
  });

  final String id;
  final String name;
  final String? attendancePolicyId;

  factory PolicyBranchOption.fromJson(Map json) {
    return PolicyBranchOption(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      attendancePolicyId: json['attendancePolicyId']?.toString(),
    );
  }
}

class PolicyEmployeeOption {
  const PolicyEmployeeOption({
    required this.id,
    required this.name,
    required this.code,
    this.attendancePolicyId,
  });

  final String id;
  final String name;
  final String code;
  final String? attendancePolicyId;

  String get label => code.isEmpty ? name : '$name · $code';

  factory PolicyEmployeeOption.fromJson(Map json) {
    final user = json['user'];
    final name = user is Map ? user['name']?.toString() ?? '' : '';
    return PolicyEmployeeOption(
      id: json['id']?.toString() ?? '',
      name: name.trim().isEmpty ? 'Employee' : name.trim(),
      code: json['employeeCode']?.toString() ?? '',
      attendancePolicyId: json['attendancePolicyId']?.toString(),
    );
  }
}
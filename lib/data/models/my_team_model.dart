int _int(dynamic value) => (value as num?)?.toInt() ?? 0;

class MyTeamDay {
  final String date; // yyyy-MM-dd
  final String code;
  final String? status;
  final int lateByMinutes;
  final int overtimeMinutes;
  final bool isLateMark;

  const MyTeamDay({
    required this.date,
    required this.code,
    this.status,
    this.lateByMinutes = 0,
    this.overtimeMinutes = 0,
    this.isLateMark = false,
  });

  bool get isIn =>
      status == 'PRESENT' || status == 'HALF_DAY' || status == 'MISSED_PUNCH';
  bool get isLate => isLateMark || lateByMinutes > 0;
  bool get isOnLeave => status == 'ON_LEAVE';
  bool get isOff => status == 'WEEKLY_OFF' || status == 'HOLIDAY';

  factory MyTeamDay.fromJson(Map<String, dynamic> json) => MyTeamDay(
    date: json['date']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    status: json['status']?.toString(),
    lateByMinutes: _int(json['lateByMinutes']),
    overtimeMinutes: _int(json['overtimeMinutes']),
    isLateMark: json['isLateMark'] == true,
  );
}

class MyTeamMember {
  final String id;
  final String employeeCode;
  final String name;
  final String branch;
  final String department;
  final Map<String, MyTeamDay> days; // date -> day
  final int present;
  final int absent;
  final int leave;
  final int lateCount;

  const MyTeamMember({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.branch,
    required this.department,
    required this.days,
    this.present = 0,
    this.absent = 0,
    this.leave = 0,
    this.lateCount = 0,
  });

  String get initials {
    final parts =
    name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final last = parts.length > 1 ? parts.last[0] : '';
    return '${parts.first[0]}$last'.toUpperCase();
  }

  String get firstName => name.trim().split(' ').first;

  factory MyTeamMember.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] is Map ? json['employee'] as Map : {};
    final totals = json['totals'] is Map ? json['totals'] as Map : {};
    final days = <String, MyTeamDay>{};
    for (final item in (json['days'] as List? ?? []).whereType<Map>()) {
      final day = MyTeamDay.fromJson(Map<String, dynamic>.from(item));
      days[day.date] = day;
    }

    return MyTeamMember(
      id: employee['id']?.toString() ?? '',
      employeeCode: employee['employeeCode']?.toString() ?? '',
      name: employee['name']?.toString() ?? '',
      branch: (employee['branch'] as Map?)?['name']?.toString() ?? '',
      department: (employee['department'] as Map?)?['name']?.toString() ?? '',
      days: days,
      present: _int(totals['present']),
      absent: _int(totals['absent']),
      leave: _int(totals['leave']),
      lateCount: _int(totals['lateCount']),
    );
  }
}

class MyTeamPage {
  final List<String> dates;
  final List<MyTeamMember> items;
  final int total;

  const MyTeamPage({
    required this.dates,
    required this.items,
    required this.total,
  });

  factory MyTeamPage.fromJson(Map<String, dynamic> json) => MyTeamPage(
    dates: (json['dates'] as List? ?? []).map((e) => e.toString()).toList(),
    items: (json['items'] as List? ?? [])
        .whereType<Map>()
        .map((e) => MyTeamMember.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    total: _int(json['total']),
  );
}
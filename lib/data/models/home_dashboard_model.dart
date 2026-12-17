class HomeDashboardData {
  const HomeDashboardData({
    this.onLeaveToday = const [],
    this.holidays = const [],
  });

  final List<OnLeaveTodayPerson> onLeaveToday;
  final List<HomeHoliday> holidays;

  factory HomeDashboardData.fromJson(Map<String, dynamic> json) {
    final leave = json['leave'] is Map
        ? Map<String, dynamic>.from(json['leave'] as Map)
        : <String, dynamic>{};
    final holiday = json['holiday'] is Map
        ? Map<String, dynamic>.from(json['holiday'] as Map)
        : <String, dynamic>{};

    final onLeaveRaw = leave['on_leave_today'];
    final holidaysRaw = holiday['holidays'];

    return HomeDashboardData(
      onLeaveToday: onLeaveRaw is List
          ? onLeaveRaw
              .whereType<Map>()
              .map(
                (e) => OnLeaveTodayPerson.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      holidays: holidaysRaw is List
          ? holidaysRaw
              .whereType<Map>()
              .map(
                (e) => HomeHoliday.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
    );
  }
}

class OnLeaveTodayPerson {
  const OnLeaveTodayPerson({
    required this.employeeId,
    required this.name,
    this.avatar,
    required this.leaveDuration,
  });

  final String employeeId;
  final String name;
  final String? avatar;
  final String leaveDuration;

  factory OnLeaveTodayPerson.fromJson(Map<String, dynamic> json) {
    final avatar = json['avatar']?.toString().trim();
    return OnLeaveTodayPerson(
      employeeId: json['employee_id']?.toString() ?? '',
      name: json['name']?.toString().trim().isNotEmpty == true
          ? json['name'].toString().trim()
          : 'Employee',
      avatar: avatar == null || avatar.isEmpty || avatar == 'null' ? null : avatar,
      leaveDuration: json['leave_duration']?.toString() ?? '',
    );
  }

  String get initials {
    final parts = name
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

class HomeHoliday {
  const HomeHoliday({
    required this.date,
    required this.name,
  });

  final String date;
  final String name;

  factory HomeHoliday.fromJson(Map<String, dynamic> json) {
    return HomeHoliday(
      date: json['date']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Holiday',
    );
  }

  DateTime? get parsedDate => DateTime.tryParse(date);

  String get displayDate {
    final parsed = parsedDate;
    if (parsed == null) return date;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[parsed.weekday - 1]}, ${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  String get dayLabel {
    final parsed = parsedDate;
    if (parsed == null) return '--';
    return parsed.day.toString().padLeft(2, '0');
  }

  String get monthLabel {
    final parsed = parsedDate;
    if (parsed == null) return '';
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return months[parsed.month - 1];
  }
}

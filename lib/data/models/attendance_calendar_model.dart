class AttendanceCalendarShift {
  final String id;
  final String name;
  final String code;
  final String startTime;
  final String endTime;
  final bool isNightShift;
  final String? colour;

  const AttendanceCalendarShift({
    required this.id,
    required this.name,
    required this.code,
    required this.startTime,
    required this.endTime,
    required this.isNightShift,
    this.colour,
  });

  factory AttendanceCalendarShift.fromJson(Map<String, dynamic> json) {
    return AttendanceCalendarShift(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      isNightShift: json['isNightShift'] == true,
      colour: json['colour']?.toString(),
    );
  }

  String get headerLabel {
    final label = name.trim().isEmpty ? code : name;
    if (label.isEmpty) return '';
    final times = [
      if (startTime.isNotEmpty) startTime,
      if (endTime.isNotEmpty) endTime,
    ].join(' - ');
    final upper = label.toUpperCase();
    return times.isEmpty ? upper : '$upper ($times)';
  }
}

class AttendanceCalendarDay {
  final String date;
  final String code;
  final String status;
  final String? attendanceId;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final int workedMinutes;
  final int lateByMinutes;
  final int earlyByMinutes;
  final int overtimeMinutes;
  final bool isLateMark;
  final bool latePenaltyApplied;
  final bool isManuallyEdited;
  final String? remarks;
  final AttendanceCalendarShift? shift;
  final bool isWeeklyOff;
  final String? holidayName;
  final String? leaveType;
  final bool unpaidLeave;
  final num leaveDays;
  final bool locked;
  final List<AttendanceDayRequest> requests;

  const AttendanceCalendarDay({
    required this.date,
    required this.code,
    required this.status,
    this.attendanceId,
    this.checkInAt,
    this.checkOutAt,
    required this.workedMinutes,
    required this.lateByMinutes,
    required this.earlyByMinutes,
    required this.overtimeMinutes,
    required this.isLateMark,
    required this.latePenaltyApplied,
    required this.isManuallyEdited,
    this.remarks,
    this.shift,
    required this.isWeeklyOff,
    this.holidayName,
    this.leaveType,
    required this.unpaidLeave,
    required this.leaveDays,
    required this.locked,
    this.requests = const [],
  });

  factory AttendanceCalendarDay.fromJson(Map<String, dynamic> json) {
    final shift = json['shift'];
    return AttendanceCalendarDay(
      date: _dayKey(json['date']),
      code: (json['code']?.toString() ?? '').toUpperCase(),
      status: (json['status']?.toString() ?? '').toUpperCase(),
      attendanceId: json['attendanceId']?.toString(),
      checkInAt: _date(json['checkInAt']),
      checkOutAt: _date(json['checkOutAt']),
      workedMinutes: _int(json['workedMinutes']),
      lateByMinutes: _int(json['lateByMinutes']),
      earlyByMinutes: _int(json['earlyByMinutes']),
      overtimeMinutes: _int(json['overtimeMinutes']),
      isLateMark: json['isLateMark'] == true,
      latePenaltyApplied: json['latePenaltyApplied'] == true,
      isManuallyEdited: json['isManuallyEdited'] == true,
      remarks: json['remarks']?.toString(),
      shift: shift is Map
          ? AttendanceCalendarShift.fromJson(Map<String, dynamic>.from(shift))
          : null,
      isWeeklyOff: json['isWeeklyOff'] == true,
      holidayName: _label(json['holiday']),
      leaveType: _label(json['leaveType']),
      unpaidLeave: json['unpaidLeave'] == true,
      leaveDays: json['leaveDays'] is num ? json['leaveDays'] as num : 0,
      locked: json['locked'] == true,
      requests: [
        if (json['requests'] is List)
          for (final item in json['requests'] as List)
            if (item is Map)
              AttendanceDayRequest.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }

  DateTime? get dateValue => DateTime.tryParse(date);

  String get logLabel {
    if (holidayName != null && holidayName!.isNotEmpty) return holidayName!;
    if (isWeeklyOff || code == 'WO') return 'Weekly off';
    if (leaveType != null && leaveType!.isNotEmpty) return leaveType!;
    return statusLabel;
  }

  String get statusLabel {
    switch (code) {
      case 'P':
        return 'Present';
      case 'A':
        return 'Absent';
      case 'L':
        return 'Leave';
      case 'WO':
        return 'Weekly off';
      case 'H':
        return 'Holiday';
      case 'HD':
        return 'Half day';
      case 'OD':
        return 'On duty';
      case 'WFH':
        return 'Work from home';
      case 'MP':
        return 'Missed punch';
      default:
        if (status.isEmpty) return code.isEmpty ? '—' : code;
        return status
            .split('_')
            .map(
              (w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}',
            )
            .join(' ');
    }
  }
}

class AttendanceCalendarTotals {
  final int present;
  final int absent;
  final int halfDays;
  final int leave;
  final int weeklyOffs;
  final int holidays;
  final num lopDays;
  final num payableDays;
  final int lateCount;
  final num otHours;
  final num paidLeave;
  final num unpaidLeave;
  final num penaltyDays;

  const AttendanceCalendarTotals({
    required this.present,
    required this.absent,
    required this.halfDays,
    required this.leave,
    required this.weeklyOffs,
    required this.holidays,
    required this.lopDays,
    required this.payableDays,
    required this.lateCount,
    required this.otHours,
    required this.paidLeave,
    required this.unpaidLeave,
    required this.penaltyDays,
  });

  factory AttendanceCalendarTotals.fromJson(Map<String, dynamic>? json) {
    final data = json ?? const {};
    return AttendanceCalendarTotals(
      present: _int(data['present']),
      absent: _int(data['absent']),
      halfDays: _int(data['halfDays']),
      leave: _int(data['leave']),
      weeklyOffs: _int(data['weeklyOffs']),
      holidays: _int(data['holidays']),
      lopDays: _num(data['lopDays']),
      payableDays: _num(data['payableDays']),
      lateCount: _int(data['lateCount']),
      otHours: _num(data['otHours']),
      paidLeave: _num(data['paidLeave']),
      unpaidLeave: _num(data['unpaidLeave']),
      penaltyDays: _num(data['penaltyDays']),
    );
  }
}

class AttendanceDayRequest {
  final String id;
  final String type;
  final String status;

  const AttendanceDayRequest({
    required this.id,
    required this.type,
    required this.status,
  });

  factory AttendanceDayRequest.fromJson(Map<String, dynamic> json) {
    return AttendanceDayRequest(
      id: json['id']?.toString() ?? '',
      type: (json['typeLabel'] ?? json['type'] ?? '').toString(),
      status: (json['status']?.toString() ?? '').toUpperCase(),
    );
  }
}

class AttendanceCalendarData {
  final String? employeeId;
  final int year;
  final int month;
  final List<AttendanceCalendarDay> days;
  final AttendanceCalendarTotals totals;

  const AttendanceCalendarData({
    this.employeeId,
    required this.year,
    required this.month,
    required this.days,
    required this.totals,
  });

  factory AttendanceCalendarData.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final days = <AttendanceCalendarDay>[];
    if (rawDays is List) {
      for (final item in rawDays) {
        if (item is Map) {
          days.add(
            AttendanceCalendarDay.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    } else if (rawDays is Map) {
      rawDays.forEach((key, value) {
        if (value is Map) {
          final map = Map<String, dynamic>.from(value);
          map['date'] = _dayKey(map['date'] ?? key);
          days.add(AttendanceCalendarDay.fromJson(map));
        }
      });
    }
    days.sort((a, b) => a.date.compareTo(b.date));
    final totals = json['totals'];
    final employee = json['employee'];
    return AttendanceCalendarData(
      employeeId: employee is Map ? employee['id']?.toString() : null,
      year: _int(json['year']),
      month: _int(json['month']),
      days: days,
      totals: AttendanceCalendarTotals.fromJson(
        totals is Map ? Map<String, dynamic>.from(totals) : null,
      ),
    );
  }

  AttendanceCalendarDay? dayOn(String date) {
    for (final day in days) {
      if (day.date == date) return day;
    }
    return null;
  }
}

class OptionalHoliday {
  final String id;
  final String date;
  final String name;
  final bool selected;

  const OptionalHoliday({
    required this.id,
    required this.date,
    required this.name,
    required this.selected,
  });

  factory OptionalHoliday.fromJson(Map<String, dynamic> json) {
    return OptionalHoliday(
      id: json['id']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      selected: json['selected'] == true,
    );
  }
}

class OptionalHolidayMine {
  final int year;
  final int limit;
  final int used;
  final List<OptionalHoliday> holidays;

  const OptionalHolidayMine({
    required this.year,
    required this.limit,
    required this.used,
    required this.holidays,
  });

  factory OptionalHolidayMine.fromJson(Map<String, dynamic> json) {
    final list = json['holidays'];
    return OptionalHolidayMine(
      year: _int(json['year']),
      limit: _int(json['limit']),
      used: _int(json['used']),
      holidays: [
        if (list is List)
          for (final item in list)
            if (item is Map)
              OptionalHoliday.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }
}

int _int(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

num _num(dynamic value) {
  if (value is num) return value;
  return num.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

String _dayKey(dynamic value) {
  final text = value?.toString().trim() ?? '';
  if (text.length >= 10) return text.substring(0, 10);
  return text;
}

String? _label(dynamic value) {
  if (value == null) return null;
  if (value is String) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
  if (value is Map) {
    final name = value['name'] ?? value['label'] ?? value['code'];
    final text = name?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

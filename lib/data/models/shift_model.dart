class DayTiming {
  const DayTiming({this.startTime, this.endTime, this.breakFrom, this.breakTo});

  final String? startTime, endTime, breakFrom, breakTo; // "HH:mm"

  factory DayTiming.fromJson(Map json) => DayTiming(
    startTime: json['startTime']?.toString(),
    endTime: json['endTime']?.toString(),
    breakFrom: json['breakFrom']?.toString(),
    breakTo: json['breakTo']?.toString(),
  );
}

class Shift {
  final String id, name, code, description;
  final String startTime, endTime; // "HH:mm"
  final String? breakFrom, breakTo;
  final bool isNightShift, isDefault, isActive;
  final bool breakPaid, breakFlexible, dailyGraceBank;
  final int breakMinutes, graceInMinutes, graceOutMinutes, assignedCount;
  final num halfDayMinHours, fullDayMinHours, outPunchWindowHours;
  final String colour; // "#00665e"
  final String shiftType; // "FIXED" | "FLEXI" | "AUTO"
  final String? totalHoursMethod;
  final Map<String, DayTiming> dayTimings;
  final List<Map> slots; // Auto shift only

  const Shift({
    required this.id,
    required this.name,
    required this.code,
    required this.startTime,
    required this.endTime,
    required this.isNightShift,
    required this.breakMinutes,
    required this.graceInMinutes,
    required this.graceOutMinutes,
    required this.halfDayMinHours,
    required this.fullDayMinHours,
    required this.colour,
    required this.isDefault,
    required this.isActive,
    this.description = '',
    this.breakFrom,
    this.breakTo,
    this.breakPaid = false,
    this.breakFlexible = false,
    this.dailyGraceBank = false,
    this.outPunchWindowHours = 16,
    this.totalHoursMethod,
    this.dayTimings = const {},
    this.shiftType = 'FIXED',
    this.assignedCount = 0,
    this.slots = const [],
  });

  factory Shift.fromJson(Map<String, dynamic> json) {
    // The API may send numbers as text ("8" or "8.00"), so accept both.
    num toNum(dynamic v, [num fallback = 0]) {
      final n = v is num ? v : num.tryParse('${v ?? ''}');
      if (n == null) return fallback;
      return n == n.roundToDouble() ? n.toInt() : n;
    }

    int toInt(dynamic v) => toNum(v).toInt();
    final count = json['_count'] as Map?;
    final days = json['dayTimings'];

    return Shift(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '09:00',
      endTime: json['endTime']?.toString() ?? '18:00',
      breakFrom: json['breakFrom']?.toString(),
      breakTo: json['breakTo']?.toString(),
      isNightShift: json['isNightShift'] == true,
      breakPaid: json['breakPaid'] == true,
      breakFlexible: json['breakFlexible'] == true,
      dailyGraceBank: json['dailyGraceBank'] == true,
      breakMinutes: toInt(json['breakMinutes']),
      graceInMinutes: toInt(json['graceInMinutes']),
      graceOutMinutes: toInt(json['graceOutMinutes']),
      halfDayMinHours: toNum(json['halfDayMinHours']),
      fullDayMinHours: toNum(json['fullDayMinHours']),
      outPunchWindowHours: toNum(json['outPunchWindowHours'], 16),
      totalHoursMethod: json['totalHoursMethod']?.toString(),
      dayTimings: days is Map
          ? {
        for (final e in days.entries)
          if (e.value is Map)
            e.key.toString(): DayTiming.fromJson(e.value as Map),
      }
          : const {},
      colour: json['colour']?.toString() ?? '#00665e',
      isDefault: json['isDefault'] == true,
      isActive: json['isActive'] != false,
      shiftType: json['shiftType']?.toString() ?? 'FIXED',
      assignedCount: toInt(count?['assignments']),
      slots: json['slots'] is List
          ? (json['slots'] as List).whereType<Map>().toList()
          : const [],
    );
  }
}
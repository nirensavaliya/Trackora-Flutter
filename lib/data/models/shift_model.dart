class Shift {
  final String id;
  final String name;
  final String code;
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final bool isNightShift;
  final int breakMinutes;
  final int graceInMinutes;
  final int graceOutMinutes;
  final num halfDayMinHours;
  final num fullDayMinHours;
  final String colour; // "#00665e"
  final bool isDefault;
  final bool isActive;
  final int assignedCount;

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
    this.assignedCount = 0,
  });

  factory Shift.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v as num?)?.toInt() ?? 0;
    final count = json['_count'] as Map?;

    return Shift(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '09:00',
      endTime: json['endTime']?.toString() ?? '18:00',
      isNightShift: json['isNightShift'] == true,
      breakMinutes: toInt(json['breakMinutes']),
      graceInMinutes: toInt(json['graceInMinutes']),
      graceOutMinutes: toInt(json['graceOutMinutes']),
      halfDayMinHours: json['halfDayMinHours'] as num? ?? 0,
      fullDayMinHours: json['fullDayMinHours'] as num? ?? 0,
      colour: json['colour']?.toString() ?? '#00665e',
      isDefault: json['isDefault'] == true,
      isActive: json['isActive'] != false,
      assignedCount: toInt(count?['assignments']),
    );
  }
}
// lib/data/models/roster_model.dart

class ShiftModel {
  final String id;
  final String name;
  final String code;
  final String startTime;
  final String endTime;
  final String colour;
  final int breakMinutes;
  final int graceInMinutes;
  final bool isNightShift;

  const ShiftModel({
    required this.id,
    required this.name,
    required this.code,
    required this.startTime,
    required this.endTime,
    required this.colour,
    required this.breakMinutes,
    required this.graceInMinutes,
    required this.isNightShift,
  });

  factory ShiftModel.fromJson(Map<String, dynamic> json) => ShiftModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    startTime: json['startTime']?.toString() ?? '',
    endTime: json['endTime']?.toString() ?? '',
    colour: json['colour']?.toString() ?? '',
    breakMinutes: (json['breakMinutes'] as num?)?.toInt() ?? 0,
    graceInMinutes: (json['graceInMinutes'] as num?)?.toInt() ?? 0,
    isNightShift: json['isNightShift'] == true,
  );
}

class RosterCell {
  final String date; // yyyy-MM-dd
  final String? shiftId;
  final String shiftCode;
  final String colour;
  final bool isWeeklyOff;
  final String? holiday;
  final String source;
  final bool locked;

  const RosterCell({
    required this.date,
    this.shiftId,
    required this.shiftCode,
    required this.colour,
    required this.isWeeklyOff,
    this.holiday,
    required this.source,
    required this.locked,
  });

  factory RosterCell.fromJson(Map<String, dynamic> json) => RosterCell(
    date: json['date']?.toString() ?? '',
    shiftId: json['shiftId']?.toString(),
    shiftCode: json['shiftCode']?.toString() ?? '',
    colour: json['colour']?.toString() ?? '',
    isWeeklyOff: json['isWeeklyOff'] == true,
    holiday: json['holiday']?.toString(),
    source: json['source']?.toString() ?? '',
    locked: json['locked'] == true,
  );
}

class RosterEmployee {
  final String id;
  final String employeeCode;
  final String name;
  final String? branchId;
  final String? branchName;
  final String? departmentId;
  final String? departmentName;
  final Map<String, RosterCell> cells;

  const RosterEmployee({
    required this.id,
    required this.employeeCode,
    required this.name,
    this.branchId,
    this.branchName,
    this.departmentId,
    this.departmentName,
    required this.cells,
  });

  factory RosterEmployee.fromJson(Map<String, dynamic> json) {
    final emp = Map<String, dynamic>.from(json['employee'] ?? {});
    final branch = emp['branch'] as Map?;
    final department = emp['department'] as Map?;
    final cells = <String, RosterCell>{};

    for (final raw in (json['cells'] as List? ?? [])) {
      final cell = RosterCell.fromJson(Map<String, dynamic>.from(raw));
      cells[cell.date] = cell;
    }

    return RosterEmployee(
      id: emp['id']?.toString() ?? '',
      employeeCode: emp['employeeCode']?.toString() ?? '',
      name: emp['name']?.toString() ?? '',
      branchId: branch?['id']?.toString(),
      branchName: branch?['name']?.toString(),
      departmentId: department?['id']?.toString(),
      departmentName: department?['name']?.toString(),
      cells: cells,
    );
  }
}
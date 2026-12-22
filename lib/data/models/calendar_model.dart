enum AwayType { leave, wfh, onDuty, other }

class AwayEntry {
  const AwayEntry({
    required this.employeeId,
    required this.name,
    required this.employeeCode,
    required this.type,
    required this.halfDay,
  });

  final String employeeId;
  final String name;
  final String employeeCode;
  final AwayType type;
  final bool halfDay;

  factory AwayEntry.fromJson(Map<String, dynamic> json) {
    return AwayEntry(
      employeeId: json['employeeId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString() ?? '',
      type: _typeFrom(json['type']?.toString() ?? ''),
      halfDay: json['half'] == true,
    );
  }

  static AwayType _typeFrom(String value) {
    switch (value.toUpperCase()) {
      case 'LEAVE':
        return AwayType.leave;
      case 'WFH':
      case 'WORK_FROM_HOME':
        return AwayType.wfh;
      case 'ON_DUTY':
        return AwayType.onDuty;
      default:
        return AwayType.other;
    }
  }
}
class ExitStartModel {
  final String employeeId;
  final DateTime lastWorkingDay;
  final String reason;

  ExitStartModel({
    required this.employeeId,
    required this.lastWorkingDay,
    required this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      'employeeId': employeeId,
      'lastWorkingDay': lastWorkingDay.toIso8601String().split('T').first,
      'reason': reason.trim(),
    };
  }
}

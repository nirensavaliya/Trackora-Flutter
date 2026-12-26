class ExitStartModel {
  final String employeeId;
  final DateTime lastWorkingDay;
  final String reason;
  final String exitType;
  final String? exitReasonId;
  final String remark;

  ExitStartModel({
    required this.employeeId,
    required this.lastWorkingDay,
    required this.reason,
    required this.exitType,
    this.exitReasonId,
    this.remark = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'employeeId': employeeId,
      'lastWorkingDay': lastWorkingDay.toIso8601String().split('T').first,
      'reason': reason.trim(),
      'exitType': exitType,
      if (exitReasonId != null) 'exitReasonId': exitReasonId,
      if (remark.trim().isNotEmpty) 'remark': remark.trim(),
    };
  }
}

class ExitReason {
  final String id;
  final String name;

  final String exitType;

  ExitReason({required this.id, required this.name, required this.exitType});

  factory ExitReason.fromJson(Map<String, dynamic> json) {
    return ExitReason(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      exitType: json['exitType']?.toString() ?? '',
    );
  }
}

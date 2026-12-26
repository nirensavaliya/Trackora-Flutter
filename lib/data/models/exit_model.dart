class ExitModel {
  final String employeeId;
  final String employeeCode;
  final String punchCode;
  final String name;
  final String designation;
  final String department;
  final String status;
  final String state;
  final String exitType;
  final String? reason;
  final String? noticeDate;
  final String? requestedBy;
  final String? remark;
  final String? lastWorkingDay;
  final int tasksTotal;
  final int tasksOpen;
  final String? fnfStatus;
  final double? fnfNet;

  ExitModel({
    required this.employeeId,
    required this.employeeCode,
    required this.punchCode,
    required this.name,
    required this.designation,
    required this.department,
    required this.status,
    required this.state,
    required this.exitType,
    this.reason,
    this.noticeDate,
    this.requestedBy,
    this.remark,
    this.lastWorkingDay,
    required this.tasksTotal,
    required this.tasksOpen,
    this.fnfStatus,
    this.fnfNet,
  });

  factory ExitModel.fromJson(Map<String, dynamic> json) {
    return ExitModel(
      employeeId: json['employeeId']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString() ?? '',
      punchCode: json['punchCode']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      designation: json['designation']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      exitType: json['exitType']?.toString() ?? '',
      reason: json['reason']?.toString(),
      noticeDate: json['noticeDate']?.toString(),
      requestedBy: json['requestedBy']?.toString(),
      remark: json['remark']?.toString(),
      lastWorkingDay: json['lastWorkingDay']?.toString(),
      tasksTotal: (json['tasksTotal'] as num?)?.toInt() ?? 0,
      tasksOpen: (json['tasksOpen'] as num?)?.toInt() ?? 0,
      fnfStatus: json['fnfStatus']?.toString(),
      fnfNet: (json['fnfNet'] as num?)?.toDouble(),
    );
  }
}

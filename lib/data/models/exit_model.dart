class ExitModel {
  final String employeeId;
  final String employeeCode;
  final String name;
  final String designation;
  final String status;
  final String? lastWorkingDay;
  final int tasksTotal;
  final int tasksOpen;
  final String? fnfStatus;
  final double? fnfNet;

  ExitModel({
    required this.employeeId,
    required this.employeeCode,
    required this.name,
    required this.designation,
    required this.status,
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
      name: json['name']?.toString() ?? '',
      designation: json['designation']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      lastWorkingDay: json['lastWorkingDay']?.toString(),
      tasksTotal: (json['tasksTotal'] as num?)?.toInt() ?? 0,
      tasksOpen: (json['tasksOpen'] as num?)?.toInt() ?? 0,
      fnfStatus: json['fnfStatus']?.toString(),
      fnfNet: (json['fnfNet'] as num?)?.toDouble(),
    );
  }
}

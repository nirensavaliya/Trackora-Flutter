class ResignationModel {
  final String id;
  final String employeeId;
  final String employeeName;
  final String employeeCode;
  final String reason;
  final String submittedOn;
  final int noticeDays;
  final String proposedLastDay;
  final String? lastWorkingDay;
  final String status;
  final String? decisionComment;
  final String? decidedAt;

  ResignationModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.employeeCode,
    required this.reason,
    required this.submittedOn,
    required this.noticeDays,
    required this.proposedLastDay,
    this.lastWorkingDay,
    required this.status,
    this.decisionComment,
    this.decidedAt,
  });

  factory ResignationModel.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] is Map
        ? Map<String, dynamic>.from(json['employee'])
        : <String, dynamic>{};

    final user = employee['user'] is Map
        ? Map<String, dynamic>.from(employee['user'])
        : <String, dynamic>{};

    return ResignationModel(
      id: json['id']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: user['name']?.toString() ?? 'Unknown Employee',
      employeeCode: employee['employeeCode']?.toString() ?? '-',
      reason: json['reason']?.toString() ?? '-',
      submittedOn: json['submittedOn']?.toString() ?? '',
      noticeDays: (json['noticeDays'] as num?)?.toInt() ?? 0,
      proposedLastDay: json['proposedLastDay']?.toString() ?? '',
      lastWorkingDay: json['lastWorkingDay']?.toString(),
      status: json['status']?.toString() ?? 'PENDING',
      decisionComment: json['decisionComment']?.toString(),
      decidedAt: json['decidedAt']?.toString(),
    );
  }
}

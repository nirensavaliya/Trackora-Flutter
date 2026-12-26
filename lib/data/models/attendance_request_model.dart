// lib/data/models/attendance_request_model.dart

class AttendanceRequest {
  final String id;
  final String type;
  final String typeLabel;
  final String date;
  final String? fromTime;
  final String? toTime;
  final String reason;
  final String status;
  final String? decisionComment;
  final DateTime? createdAt;
  final DateTime? decidedAt;

  const AttendanceRequest({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.date,
    this.fromTime,
    this.toTime,
    required this.reason,
    required this.status,
    this.decisionComment,
    this.createdAt,
    this.decidedAt,
  });

  factory AttendanceRequest.fromJson(Map<String, dynamic> json) =>
      AttendanceRequest(
        id: json['id']?.toString() ?? '',
        type: (json['type']?.toString() ?? '').toUpperCase(),
        typeLabel:
            json['typeLabel']?.toString() ?? json['type']?.toString() ?? '',
        date: json['date']?.toString() ?? '',
        fromTime: json['fromTime']?.toString(),
        toTime: json['toTime']?.toString(),
        reason: json['reason']?.toString() ?? '',
        status: (json['status']?.toString() ?? '').toUpperCase(),
        decisionComment: json['decisionComment']?.toString(),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
        decidedAt: DateTime.tryParse(json['decidedAt']?.toString() ?? ''),
      );

  AttendanceRequest copyWith({String? status}) {
    return AttendanceRequest(
      id: id,
      type: type,
      typeLabel: typeLabel,
      date: date,
      fromTime: fromTime,
      toTime: toTime,
      reason: reason,
      status: status ?? this.status,
      decisionComment: decisionComment,
      createdAt: createdAt,
      decidedAt: decidedAt,
    );
  }
}

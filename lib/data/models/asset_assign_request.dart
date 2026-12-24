import 'package:intl/intl.dart';

/// Request body for POST /assets/{id}/assign
class AssetAssignRequest {
  final String employeeId;
  final DateTime issuedAt;
  final String condition;
  final String? note;

  const AssetAssignRequest({
    required this.employeeId,
    required this.issuedAt,
    required this.condition,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'employeeId': employeeId,
    'issuedAt': DateFormat('yyyy-MM-dd').format(issuedAt),
    if (condition.isNotEmpty) 'condition': condition,
    if (note != null && note!.isNotEmpty) 'note': note,
  };
}

import 'package:intl/intl.dart';

/// Request body for POST /assets/{id}/return
class AssetReturnRequest {
  final DateTime returnedAt;
  final String condition;
  final String status;
  final double? recoveryAmount;
  final String? note;

  const AssetReturnRequest({
    required this.returnedAt,
    required this.condition,
    required this.status,
    this.recoveryAmount,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'returnedAt': DateFormat('yyyy-MM-dd').format(returnedAt),
    if (condition.isNotEmpty) 'condition': condition,
    'status': status,
    if (recoveryAmount != null) 'recoveryAmount': recoveryAmount,
    if (note != null && note!.isNotEmpty) 'note': note,
  };
}

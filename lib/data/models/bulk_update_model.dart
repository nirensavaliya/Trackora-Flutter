class BulkUpdateRequest {
  final List<String> employeeIds;
  final Map<String, dynamic> changes; // only the fields being changed
  final DateTime effectiveDate;
  final String remark;

  const BulkUpdateRequest({
    required this.employeeIds,
    required this.changes,
    required this.effectiveDate,
    this.remark = '',
  });

  Map<String, dynamic> toJson() {
    String two(int n) => n.toString().padLeft(2, '0');
    return {
      'employeeIds': employeeIds,
      'changes': changes,
      'effectiveDate':
          '${effectiveDate.year}-${two(effectiveDate.month)}-${two(effectiveDate.day)}',
      if (remark.trim().isNotEmpty) 'remark': remark.trim(),
    };
  }
}

class BulkUpdateResponse {
  final int done;
  final int failed;
  final List<BulkUpdateResult> results;

  const BulkUpdateResponse({
    required this.done,
    required this.failed,
    required this.results,
  });

  /// Pass the `data` object of the API response.
  factory BulkUpdateResponse.fromJson(Map<String, dynamic> json) {
    return BulkUpdateResponse(
      done: (json['done'] as num?)?.toInt() ?? 0,
      failed: (json['failed'] as num?)?.toInt() ?? 0,
      results: (json['results'] as List? ?? [])
          .whereType<Map>()
          .map((e) => BulkUpdateResult.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class BulkUpdateResult {
  final String employeeId;
  final bool ok;
  final String message;
  final String name;
  final String employeeCode;

  const BulkUpdateResult({
    required this.employeeId,
    required this.ok,
    this.message = '',
    this.name = '',
    this.employeeCode = '',
  });

  factory BulkUpdateResult.fromJson(Map<String, dynamic> json) {
    return BulkUpdateResult(
      employeeId: json['employeeId']?.toString() ?? '',
      ok: json['ok'] == true,
      message: json['message']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString() ?? '',
    );
  }
}

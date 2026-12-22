class ApprovalApprover {
  final String id;
  final String name;

  const ApprovalApprover({required this.id, required this.name});

  factory ApprovalApprover.fromJson(Map<String, dynamic> json) =>
      ApprovalApprover(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
      );
}

class ApprovalRequester {
  final String employeeId;
  final String employeeCode;
  final String name;
  final String userId;

  const ApprovalRequester({
    required this.employeeId,
    required this.employeeCode,
    required this.name,
    required this.userId,
  });

  factory ApprovalRequester.fromJson(Map<String, dynamic> json) =>
      ApprovalRequester(
        employeeId: json['employeeId']?.toString() ?? '',
        employeeCode: json['employeeCode']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        userId: json['userId']?.toString() ?? '',
      );
}

class ApprovalItem {
  final String id;
  final String module;
  final String moduleLabel;
  final String entityId;
  final String status;
  final String flowName;
  final int currentStep;
  final int totalSteps;
  final String stepLabel;
  final List<ApprovalApprover> approvers;
  final ApprovalRequester requester;
  final String title;
  final Map<String, dynamic> fields;
  final DateTime? stepStartedAt;
  final DateTime? createdAt;
  final DateTime? decidedAt;

  const ApprovalItem({
    required this.id,
    required this.module,
    required this.moduleLabel,
    required this.entityId,
    required this.status,
    required this.flowName,
    required this.currentStep,
    required this.totalSteps,
    required this.stepLabel,
    required this.approvers,
    required this.requester,
    required this.title,
    required this.fields,
    this.stepStartedAt,
    this.createdAt,
    this.decidedAt,
  });

  String get reason => fields['reason']?.toString() ?? '';

  String get waitingLabel {
    final started = stepStartedAt ?? createdAt;
    if (started == null) return '-';
    final days = DateTime.now().difference(started.toLocal()).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return '1 day';
    return '$days days';
  }

  factory ApprovalItem.fromJson(Map<String, dynamic> json) {
    final requester = json['requester'] is Map
        ? Map<String, dynamic>.from(json['requester'] as Map)
        : <String, dynamic>{};
    final fields = json['fields'] is Map
        ? Map<String, dynamic>.from(json['fields'] as Map)
        : <String, dynamic>{};

    return ApprovalItem(
      id: json['id']?.toString() ?? '',
      module: json['module']?.toString() ?? '',
      moduleLabel: json['moduleLabel']?.toString() ?? '',
      entityId: json['entityId']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      flowName: json['flowName']?.toString() ?? '',
      currentStep: (json['currentStep'] as num?)?.toInt() ?? 0,
      totalSteps: (json['totalSteps'] as num?)?.toInt() ?? 0,
      stepLabel: json['stepLabel']?.toString() ?? '',
      approvers: (json['approvers'] as List? ?? [])
          .whereType<Map>()
          .map((e) => ApprovalApprover.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      requester: ApprovalRequester.fromJson(requester),
      title: json['title']?.toString() ?? '',
      fields: fields,
      stepStartedAt: DateTime.tryParse(json['stepStartedAt']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      decidedAt: DateTime.tryParse(json['decidedAt']?.toString() ?? ''),
    );
  }
}

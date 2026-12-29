class HelpdeskAgent {
  final String id;
  final String name;

  HelpdeskAgent({required this.id, required this.name});

  factory HelpdeskAgent.fromJson(Map<String, dynamic> json) => HelpdeskAgent(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
  );
}

//helpdesk category model
class HelpdeskCategory {
  final String id;
  final String name;
  final int slaHours;
  final bool confidential;
  final String? defaultAssigneeUserId;
  final List<String> viewerUserIds;
  final bool active;

  HelpdeskCategory({
    required this.id,
    required this.name,
    required this.slaHours,
    required this.confidential,
    this.defaultAssigneeUserId,
    this.viewerUserIds = const [],
    this.active = true,
  });

  /// [fallbackAssigneeId] is used when the server does not return
  /// defaultAssigneeUserId in the list response.
  factory HelpdeskCategory.fromJson(
      Map<String, dynamic> json, {
        String? fallbackAssigneeId,
        bool? fallbackActive,
      }) {
    // defaultAssigneeUserId alag-alag shapes me aa sakta hai
    String? assigneeId = json['defaultAssigneeUserId']?.toString().trim();

    if (assigneeId == null || assigneeId.isEmpty) {
      final nested = json['defaultAssignee'];
      if (nested is Map) {
        assigneeId = nested['id']?.toString().trim();
      }
    }

    if (assigneeId == null || assigneeId.isEmpty) {
      assigneeId = fallbackAssigneeId;
    }

    return HelpdeskCategory(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      slaHours: (json['slaHours'] as num?)?.toInt() ?? 0,
      confidential: json['confidential'] == true,
      defaultAssigneeUserId: assigneeId,
      viewerUserIds: ((json['viewerUserIds'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      active: json['isActive'] == null
          ? (fallbackActive ?? true)
          : json['isActive'] == true,
    );
  }
}

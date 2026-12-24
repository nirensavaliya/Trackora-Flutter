class LetterTemplateModel {
  const LetterTemplateModel({
    required this.id,
    required this.tenantId,
    required this.type,
    required this.name,
    required this.body,
    required this.letterhead,
    this.signatoryName,
    this.signatoryTitle,
    required this.requiresAck,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
    this.extraFields = const [],
  });

  final String id;
  final String tenantId;
  final String type;
  final String name;
  final String body;
  final bool letterhead;
  final String? signatoryName;
  final String? signatoryTitle;
  final bool requiresAck;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<String> extraFields;

  factory LetterTemplateModel.fromJson(Map<String, dynamic> json) {
    return LetterTemplateModel(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      letterhead: json['letterhead'] as bool? ?? true,
      signatoryName: json['signatoryName']?.toString(),
      signatoryTitle: json['signatoryTitle']?.toString(),
      requiresAck: json['requiresAck'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      updatedAt: DateTime.tryParse('${json['updatedAt']}'),
      // String list ya object list, dono se naam nikal leta hai
      extraFields: (json['extraFields'] as List? ?? [])
          .map((e) => e is Map
          ? '${e['label'] ?? e['name'] ?? e['key'] ?? ''}'
          : e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'type': type,
    'name': name,
    'body': body,
    'letterhead': letterhead,
    'signatoryName': signatoryName,
    'signatoryTitle': signatoryTitle,
    'requiresAck': requiresAck,
    'isActive': isActive,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    'extraFields': extraFields,
  };
}
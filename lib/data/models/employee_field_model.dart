class CustomFieldModel {
  const CustomFieldModel({
    required this.id,
    required this.tenantId,
    required this.entity,
    required this.key,
    required this.label,
    required this.type,
    required this.options,
    required this.required,
    required this.visibleToEmployee,
    required this.editableByEmployee,
    required this.sortOrder,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final String id, tenantId, entity, key, label, type;
  final List<String> options;
  final bool required, visibleToEmployee, editableByEmployee, isActive;
  final int sortOrder;
  final DateTime? createdAt, updatedAt;

  factory CustomFieldModel.fromJson(Map<String, dynamic> json) {
    return CustomFieldModel(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      entity: json['entity']?.toString() ?? 'EMPLOYEE',
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      type: json['type']?.toString() ?? 'TEXT',
      options:
      (json['options'] as List? ?? []).map((e) => e.toString()).toList(),
      required: json['required'] as bool? ?? false,
      visibleToEmployee: json['visibleToEmployee'] as bool? ?? true,
      editableByEmployee: json['editableByEmployee'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      updatedAt: DateTime.tryParse('${json['updatedAt']}'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'entity': entity,
    'key': key,
    'label': label,
    'type': type,
    'options': options,
    'required': required,
    'visibleToEmployee': visibleToEmployee,
    'editableByEmployee': editableByEmployee,
    'sortOrder': sortOrder,
    'isActive': isActive,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
}
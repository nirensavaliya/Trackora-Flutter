/// GET /roles/permissions -> data.permissions
class PermissionModel {
  const PermissionModel({
    required this.key,
    required this.group,
    required this.label,
    required this.scoped,
  });

  final String key;
  final String group;
  final String label;
  final bool scoped;

  factory PermissionModel.fromJson(Map<String, dynamic> json) {
    return PermissionModel(
      key: json['key']?.toString() ?? '',
      group: json['group']?.toString() ?? 'Other',
      label: json['label']?.toString() ?? json['key']?.toString() ?? '',
      scoped: json['scoped'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() =>
      {'key': key, 'group': group, 'label': label, 'scoped': scoped};
}

/// GET /roles -> data[]
class RoleModel {
  const RoleModel({
    required this.id,
    required this.name,
    required this.description,
    required this.isSystem,
    this.systemKey,
    required this.defaultScope,
    required this.scopeLabel,
    required this.permissions,
    required this.locked,
    required this.userCount,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final bool isSystem;
  final String? systemKey;
  final Map<String, dynamic> defaultScope;
  final String scopeLabel; // API: defaultScopeLabel
  final Set<String> permissions;
  final bool locked; // API: permissionsLocked
  final int userCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      isSystem: json['isSystem'] as bool? ?? false,
      systemKey: json['systemKey']?.toString(),
      defaultScope:
      Map<String, dynamic>.from(json['defaultScope'] as Map? ?? {}),
      scopeLabel: json['defaultScopeLabel']?.toString() ?? '',
      permissions: (json['permissions'] as List? ?? [])
          .map((e) => e.toString())
          .toSet(),
      locked: json['permissionsLocked'] as bool? ?? false,
      userCount: (json['userCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      updatedAt: DateTime.tryParse('${json['updatedAt']}'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'isSystem': isSystem,
    'systemKey': systemKey,
    'defaultScope': defaultScope,
    'defaultScopeLabel': scopeLabel,
    'permissions': permissions.toList(),
    'permissionsLocked': locked,
    'userCount': userCount,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
}

/// Branch / Department ke liye
class OptionModel {
  const OptionModel({required this.id, required this.name});

  final String id;
  final String name;

  factory OptionModel.fromJson(Map<String, dynamic> json) {
    return OptionModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}
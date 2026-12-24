class AssetModel {
  final String id;
  final String tenantId;
  final String tag;
  final String type;
  final String name;
  final String serial;
  final DateTime? purchaseDate;
  final double cost;
  final String status;
  final String? notes;
  final String? holderName;
  final DateTime? issuedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AssetModel({
    required this.id,
    required this.tenantId,
    required this.tag,
    required this.type,
    required this.name,
    required this.serial,
    required this.cost,
    required this.status,
    this.purchaseDate,
    this.notes,
    this.holderName,
    this.createdAt,
    this.updatedAt, this.issuedAt,
  });

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      tag: json['tag']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      serial: json['serial']?.toString() ?? '',
      cost: double.tryParse(json['cost']?.toString() ?? '') ?? 0,
      status: json['status'] == 'IN_REPAIR'
          ? 'REPAIR'
          : json['status']?.toString() ?? 'IN_STOCK',
      purchaseDate: _date(json['purchaseDate']),
      notes: json['notes']?.toString(),
      holderName: _holderName(json['holder']),
      issuedAt: _date(
        json['holder'] is Map ? json['holder']['issuedAt'] : null,
      ),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  static DateTime? _date(dynamic value) =>
      DateTime.tryParse(value?.toString() ?? '');

  // The sample response only has "holder": null, so common shapes are handled.
  static String? _holderName(dynamic holder) {
    if (holder == null) return null;
    if (holder is String) return holder;
    if (holder is! Map) return null;

    final name = holder['name'] ?? holder['fullName'];
    if (name != null) return name.toString();

    final full = '${holder['firstName'] ?? ''} ${holder['lastName'] ?? ''}'
        .trim();
    return full.isEmpty ? null : full;
  }
}

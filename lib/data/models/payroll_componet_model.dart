class PayRollComponentModel {
  const PayRollComponentModel({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.code,
    required this.type,
    required this.calc,
    required this.value,
    this.formula,
    required this.isTaxable,
    required this.partOfPfWage,
    required this.partOfEsiWage,
    required this.isProratedByAttendance,
    required this.showOnPayslip,
    required this.sortOrder,
    this.order,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String tenantId;
  final String name;
  final String code;
  final String type;
  final String calc;
  final num value;
  final String? formula;
  final bool isTaxable;
  final bool partOfPfWage;
  final bool partOfEsiWage;
  final bool isProratedByAttendance;
  final bool showOnPayslip;
  final int sortOrder;
  final int? order;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory PayRollComponentModel.fromJson(Map<String, dynamic> json) {
    return PayRollComponentModel(
      id: json['id']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      type: json['type']?.toString() ?? 'EARNING',
      calc: json['calc']?.toString() ?? 'FIXED',
      // value String me aaye ("50") to bhi chalega
      value: num.tryParse('${json['value']}') ?? 0,
      formula: json['formula']?.toString(),
      isTaxable: json['isTaxable'] as bool? ?? true,
      partOfPfWage: json['partOfPfWage'] as bool? ?? false,
      partOfEsiWage: json['partOfEsiWage'] as bool? ?? false,
      isProratedByAttendance: json['isProratedByAttendance'] as bool? ?? true,
      showOnPayslip: json['showOnPayslip'] as bool? ?? true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      order: (json['order'] as num?)?.toInt(),
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      updatedAt: DateTime.tryParse('${json['updatedAt']}'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'name': name,
    'code': code,
    'type': type,
    'calc': calc,
    'value': value,
    'formula': formula,
    'isTaxable': isTaxable,
    'partOfPfWage': partOfPfWage,
    'partOfEsiWage': partOfEsiWage,
    'isProratedByAttendance': isProratedByAttendance,
    'showOnPayslip': showOnPayslip,
    'sortOrder': sortOrder,
    if (order != null) 'order': order,
    'isActive': isActive,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
}
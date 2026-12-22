class ExpenseCategoryModel {
  final String id;
  final String name;
  final double? monthlyLimit; // null = no limit
  final bool needsReceipt;
  final bool isActive;

  const ExpenseCategoryModel({
    required this.id,
    required this.name,
    this.monthlyLimit,
    required this.needsReceipt,
    required this.isActive,
  });

  factory ExpenseCategoryModel.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      monthlyLimit: double.tryParse(json['monthlyLimit']?.toString() ?? ''),
      needsReceipt: json['needsReceipt'] == true,
      isActive: json['isActive'] == true,
    );
  }

  String get limitText {
    final limit = monthlyLimit;
    if (limit == null) return 'No limit';
    final decimals = limit == limit.roundToDouble() ? 0 : 2;
    return '₹${limit.toStringAsFixed(decimals)}';
  }
}

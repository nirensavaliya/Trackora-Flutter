class Designation {
  final String id;
  final String name;
  final int employeeCount;

  const Designation({
    required this.id,
    required this.name,
    this.employeeCount = 0,
  });

  /// POST/PATCH ke response me `_count` nahi aata,
  /// isliye purana count [fallbackCount] se rakhte hain.
  factory Designation.fromJson(
      Map<String, dynamic> json, {
        int fallbackCount = 0,
      }) {
    final count = json['_count'] as Map<String, dynamic>?;
    return Designation(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      employeeCount: (count?['employees'] as num?)?.toInt() ?? fallbackCount,
    );
  }
}
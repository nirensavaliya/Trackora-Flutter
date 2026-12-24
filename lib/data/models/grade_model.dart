class Grade {
  final String id;
  final String name;
  final int employeeCount;

  const Grade({
    required this.id,
    required this.name,
    this.employeeCount = 0,
  });

  /// POST/PATCH ke response me `_count` nahi aata,
  /// isliye purana count [fallbackCount] se rakhte hain.
  factory Grade.fromJson(
      Map<String, dynamic> json, {
        int fallbackCount = 0,
      }) {
    final count = json['_count'] as Map<String, dynamic>?;
    return Grade(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      employeeCount: (count?['employees'] as num?)?.toInt() ?? fallbackCount,
    );
  }
}
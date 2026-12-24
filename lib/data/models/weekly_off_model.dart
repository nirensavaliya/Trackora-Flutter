/// API ke day keys, screen ke order me.
const weekDays = <String, String>{
  'MON': 'Monday',
  'TUE': 'Tuesday',
  'WED': 'Wednesday',
  'THU': 'Thursday',
  'FRI': 'Friday',
  'SAT': 'Saturday',
  'SUN': 'Sunday',
};

const weekLabels = <int, String>{
  1: '1st',
  2: '2nd',
  3: '3rd',
  4: '4th',
  5: '5th',
};

enum OffMode {
  working('Working'),
  everyWeek('Every week'),
  someWeeks('Some weeks');

  const OffMode(this.label);
  final String label;
}

/// "1st, 2nd, 4th Monday · Every Sunday"
/// [rules] me value "all" ya week numbers ki list hoti hai.
String describeRules(Map<String, dynamic> rules) {
  final parts = <String>[];
  for (final day in weekDays.entries) {
    final value = rules[day.key];
    if (value == 'all') {
      parts.add('Every ${day.value}');
    } else if (value is List && value.isNotEmpty) {
      final weeks = value.map((w) => weekLabels[w] ?? '$w').join(', ');
      parts.add('$weeks ${day.value}');
    }
  }
  return parts.isEmpty ? 'No weekly off' : parts.join(' · ');
}

class WeeklyOffPattern {
  final String id;
  final String name;
  final Map<String, dynamic> rules;
  final bool isDefault;
  final int assignedCount;
  final List<String> thisMonth; // "2026-12-06"

  const WeeklyOffPattern({
    required this.id,
    required this.name,
    required this.rules,
    required this.isDefault,
    this.assignedCount = 0,
    this.thisMonth = const [],
  });

  factory WeeklyOffPattern.fromJson(Map<String, dynamic> json) {
    final count = json['_count'] as Map?;
    return WeeklyOffPattern(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      rules: Map<String, dynamic>.from(json['rules'] as Map? ?? {}),
      isDefault: json['isDefault'] == true,
      assignedCount: (count?['assignments'] as num?)?.toInt() ?? 0,
      thisMonth: (json['thisMonth'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  /// "2026-12"
  String get monthLabel {
    if (thisMonth.isNotEmpty) return thisMonth.first.substring(0, 7);
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  /// "6, 13, 20, 27"
  String get offDates => thisMonth.isEmpty
      ? '-'
      : thisMonth.map((d) => int.parse(d.substring(8, 10))).join(', ');
}
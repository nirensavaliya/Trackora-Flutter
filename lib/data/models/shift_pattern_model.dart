// lib/data/models/shift_pattern_model.dart
class PatternBlock {
  const PatternBlock({required this.week, required this.days});

  final int week;
  final Map<String, String?> days; // 'MON' -> shift id, or null

  factory PatternBlock.fromJson(Map json) => PatternBlock(
    week: (json['week'] as num?)?.toInt() ?? 1,
    days: {
      for (final e in ((json['days'] as Map?) ?? {}).entries)
        '${e.key}': e.value?.toString(),
    },
  );
}

class ShiftPattern {
  const ShiftPattern({
    required this.id,
    required this.name,
    required this.description,
    required this.patternType,
    required this.changeMode,
    required this.everyWeeks,
    required this.isActive,
    required this.employeeCount,
    required this.blocks,
  });

  final String id, name, description, patternType, changeMode;
  final int everyWeeks, employeeCount;
  final bool isActive;
  final List<PatternBlock> blocks;

  String get typeLabel => switch (patternType) {
    'WEEKLY' => 'Weekly',
    'MONTHLY' => 'Monthly',
    'CUSTOM' => 'Custom',
    _ => patternType,
  };

  String get cadence => changeMode == 'EVERY_N_WEEKS'
      ? 'Every $everyWeeks week${everyWeeks == 1 ? '' : 's'}'
      : 'Calendar weeks of the month';

  String get blockLabel =>
      '${blocks.length} week block${blocks.length == 1 ? '' : 's'}';

  factory ShiftPattern.fromJson(Map json) => ShiftPattern(
    id: '${json['id'] ?? ''}',
    name: '${json['name'] ?? ''}',
    description: '${json['description'] ?? ''}',
    patternType: '${json['patternType'] ?? 'WEEKLY'}',
    changeMode: '${json['changeMode'] ?? 'EVERY_N_WEEKS'}',
    everyWeeks: (json['everyWeeks'] as num?)?.toInt() ?? 1,
    isActive: json['isActive'] != false,
    employeeCount: (json['employeeCount'] as num?)?.toInt() ?? 0,
    blocks: [
      for (final b in (json['blocks'] as List?) ?? [])
        PatternBlock.fromJson(b as Map),
    ],
  );
}

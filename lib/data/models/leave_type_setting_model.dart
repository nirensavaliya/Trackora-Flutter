/// Edit form ko server ke saare fields chahiye, isliye poora JSON [raw] me
/// rakhte hain. Keys wahi hain jo API me hain.
class LeaveTypeSetting {
  final Map<String, dynamic> raw;

  const LeaveTypeSetting(this.raw);

  factory LeaveTypeSetting.fromJson(Map<String, dynamic> json) =>
      LeaveTypeSetting(Map<String, dynamic>.from(json));

  String get id => raw['id']?.toString() ?? '';
  String get name => raw['name']?.toString() ?? '';
  String get code => raw['code']?.toString() ?? '';
  bool get isPaid => raw['isPaid'] == true;
  bool get isActive => raw['isActive'] != false;
  num get annualQuota => raw['annualQuota'] as num? ?? 0;

  String get accrualText {
    final type = raw['accrualType']?.toString() ?? '';
    return '${type.replaceAll('_', ' ').toLowerCase()} · '
        '${raw['accrualAmount'] ?? 0}';
  }

  String get yearEndText {
    final parts = [
      if (raw['carryForward'] == true) 'carry forward',
      if (raw['encashable'] == true) 'encash',
      if (raw['lapseAtYearEnd'] == true) 'lapse',
    ];
    return parts.isEmpty ? '—' : parts.join(', ');
  }

  String get rulesText {
    final parts = [
      if (raw['allowHalfDay'] == true) 'Half day',
      if (raw['allowNegativeBalance'] == true) 'Negative balance',
      if (raw['isCompOff'] == true) 'Comp-off',
      if (raw['countWeeklyOffsInBetween'] == true ||
          raw['countHolidaysInBetween'] == true)
        'Sandwich',
    ];
    return parts.isEmpty ? '—' : parts.join(', ');
  }
}
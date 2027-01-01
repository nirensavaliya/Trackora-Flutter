import '../../screens/salary/salary_screen.dart';
// ---------------- Model ----------------

class SalaryTemplate {
  const SalaryTemplate({
    required this.name,
    required this.isDefault,
    required this.description,
    required this.structureBy,
    required this.structureType,
    required this.actionBy,
    required this.updatedAt,
    required this.lines,
  });

  final String name;
  final bool isDefault;
  final String description;
  final String structureBy;
  final String structureType;
  final String actionBy;
  final DateTime? updatedAt;
  final List<SalaryTemplateLine> lines;

  factory SalaryTemplate.fromJson(Map<String, dynamic> json) {
    final lines = [
      for (final line in json['lines'] as List? ?? const [])
        if (line is Map)
          SalaryTemplateLine.fromJson(Map<String, dynamic>.from(line)),
    ]..sort((a, b) => a.order.compareTo(b.order));

    return SalaryTemplate(
      name: _s(json['name']),
      isDefault: json['isDefault'] == true,
      description: _s(json['description']),
      structureBy: _joined(json['structureBy']),
      structureType: _joined(json['structureType']),
      actionBy: _s(json['actionBy']),
      updatedAt: DateTime.tryParse(_s(json['updatedAt']))?.toLocal(),
      lines: lines,
    );
  }
}

String _s(dynamic v) => v?.toString().trim() ?? '';

/// "MONTHLY" -> "Monthly", "PERCENT_OF_CTC" -> "Percent of ctc"
String _title(String v) {
  if (v.isEmpty) return '';
  final text = v.replaceAll('_', ' ').toLowerCase();
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

String _joined(dynamic v) =>
    v is List ? v.map((e) => _title(_s(e))).join(', ') : _title(_s(v));

class SalaryTemplateLine {
  const SalaryTemplateLine({
    required this.name,
    required this.calc,
    required this.value,
    required this.formula,
    required this.order,
  });

  final String name;
  final String calc;
  final num value;
  final String formula;
  final int order;

  factory SalaryTemplateLine.fromJson(Map<String, dynamic> json) {
    final component = json['component'] is Map ? json['component'] as Map : {};
    return SalaryTemplateLine(
      name: _s(component['name']),
      calc: _s(json['calc']),
      value: num.tryParse(_s(json['value'])) ?? 0,
      formula: _s(json['formula']),
      order: int.tryParse(_s(component['order'])) ?? 0,
    );
  }

  String get rule {
    switch (calc) {
      case 'PERCENT_OF_CTC':
        return '$value% of CTC';
      case 'PERCENT_OF_BASIC':
        return '$value% of Basic';
      case 'BALANCING':
        return 'Balancing amount';
      case 'FORMULA':
        return formula.isEmpty ? 'Formula' : formula;
      case 'FIXED':
        return '₹$value';
      default:
        return '${_title(calc)} $value';
    }
  }
}

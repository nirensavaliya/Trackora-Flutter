num _num(dynamic value) {
  if (value is num) return value;
  return num.tryParse(value?.toString() ?? '') ?? 0;
}

String _text(dynamic value) => value?.toString().trim() ?? '';

class PreviousEmploymentRow {
  final String month;
  final num gross;
  final num employeePf;
  final num professionalTax;
  final num incomeTax;

  const PreviousEmploymentRow({
    required this.month,
    required this.gross,
    required this.employeePf,
    required this.professionalTax,
    required this.incomeTax,
  });

  factory PreviousEmploymentRow.fromJson(Map<String, dynamic> json) {
    return PreviousEmploymentRow(
      month: _text(json['month'] ?? json['monthYear'] ?? json['period']),
      gross: _num(json['gross'] ?? json['grossSalary']),
      employeePf: _num(json['employeePf'] ?? json['employeePF'] ?? json['pf']),
      professionalTax: _num(json['professionalTax'] ?? json['pt']),
      incomeTax: _num(json['incomeTax'] ?? json['tds']),
    );
  }
}

class PreviousEmploymentData {
  final String financialYear;
  final String employeeId;
  final String employeeName;
  final String employeeCode;
  final List<PreviousEmploymentRow> rows;

  const PreviousEmploymentData({
    required this.financialYear,
    required this.employeeId,
    required this.employeeName,
    required this.employeeCode,
    required this.rows,
  });

  factory PreviousEmploymentData.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] is Map
        ? Map<String, dynamic>.from(json['employee'] as Map)
        : <String, dynamic>{};
    final rows = json['rows'];
    return PreviousEmploymentData(
      financialYear: _text(json['financialYear']),
      employeeId: _text(employee['id']),
      employeeName: _text(employee['name']),
      employeeCode: _text(employee['employeeCode']),
      rows: [
        if (rows is List)
          for (final item in rows)
            if (item is Map)
              PreviousEmploymentRow.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }
}

class OpeningBalance {
  final String employeeId;
  final String employeeCode;
  final String name;
  final num? taxableIncome;
  final num? tds;
  final String note;

  const OpeningBalance({
    required this.employeeId,
    required this.employeeCode,
    required this.name,
    this.taxableIncome,
    this.tds,
    this.note = '',
  });

  bool get hasOpening => taxableIncome != null || tds != null;

  String get label =>
      employeeCode.isEmpty ? name : '$name · $employeeCode';

  factory OpeningBalance.fromJson(Map<String, dynamic> json) {
    final opening = json['opening'] is Map
        ? Map<String, dynamic>.from(json['opening'] as Map)
        : null;
    return OpeningBalance(
      employeeId: _text(json['employeeId']),
      employeeCode: _text(json['employeeCode']),
      name: _text(json['name']),
      taxableIncome: opening == null ? null : _num(opening['taxableIncome']),
      tds: opening == null ? null : _num(opening['tds']),
      note: opening == null ? '' : _text(opening['note']),
    );
  }
}

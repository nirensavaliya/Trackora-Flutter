import 'employee_model.dart';

class EarningsResponse {
  final bool success;
  final EarningsModel? data;
  final String? message;

  EarningsResponse({required this.success, this.data, this.message});

  factory EarningsResponse.fromJson(Map<String, dynamic> json) {
    return EarningsResponse(
      success: json['success'] ?? false,
      data: json['data'] is Map
          ? EarningsModel.fromJson(Map<String, dynamic>.from(json['data']))
          : null,
      message: json['message']?.toString(),
    );
  }
}

class EarningsModel {
  final Employee? employee;
  final EarningsPeriod? period;

  final double monthlySalary;
  final double overtime;
  final bool overtimeEnabled;
  final double overtimeRatePerHour;
  final double bonus;
  final double pf;
  final double tax;
  final double employeeTax;
  final double leaveDeduction;
  final double deductedTotal;
  final double additions;
  final double adjustments;
  final double netPay;

  final List<EarningsComponent> components;
  final List<EarningsLedger> ledger;

  EarningsModel({
    this.employee,
    this.period,
    required this.monthlySalary,
    required this.overtime,
    this.overtimeEnabled = false,
    this.overtimeRatePerHour = 0,
    required this.bonus,
    required this.pf,
    required this.tax,
    required this.employeeTax,
    required this.leaveDeduction,
    required this.deductedTotal,
    required this.additions,
    required this.adjustments,
    required this.netPay,
    this.components = const [],
    this.ledger = const [],
  });

  double get otherAdditions => overtime + bonus + adjustments;

  factory EarningsModel.fromJson(Map<String, dynamic> json) {
    return EarningsModel(
      employee: json['employee'] is Map
          ? Employee.fromJson(Map<String, dynamic>.from(json['employee']))
          : null,

      period: json['period'] is Map
          ? EarningsPeriod.fromJson(Map<String, dynamic>.from(json['period']))
          : null,

      monthlySalary: _toDouble(json['monthlySalary']),
      overtime: _toDouble(json['overtime']),
      overtimeEnabled: json['employee'] is Map &&
          json['employee']['overtimeEnabled'] == true,
      overtimeRatePerHour: _toDouble(
        json['employee'] is Map ? json['employee']['overtimeRatePerHour'] : null,
      ),
      bonus: _toDouble(json['bonus']),
      pf: _toDouble(json['pf']),
      tax: _toDouble(json['tax']),
      employeeTax: _toDouble(json['employeeTax']),
      leaveDeduction: _toDouble(json['leaveDeduction']),
      deductedTotal: _toDouble(json['deductedTotal']),
      additions: _toDouble(json['additions']),
      adjustments: _toDouble(json['adjustments']),
      netPay: _toDouble(json['netPay']),

      components: (json['components'] as List? ?? [])
          .whereType<Map>()
          .map(
            (item) =>
                EarningsComponent.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),

      ledger: (json['ledger'] as List? ?? [])
          .whereType<Map>()
          .map(
            (item) => EarningsLedger.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }
}

// SALARY COMPONENTS

class EarningsComponent {
  final String key;
  final String label;
  final double amount;
  final String kind;
  final bool enabled;

  EarningsComponent({
    required this.key,
    required this.label,
    required this.amount,
    required this.kind,
    required this.enabled,
  });

  factory EarningsComponent.fromJson(Map<String, dynamic> json) {
    return EarningsComponent(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      amount: EarningsModel._toDouble(json['amount']),
      kind: json['kind']?.toString() ?? '',
      enabled: json['enabled'] == true,
    );
  }

  bool get isDeduction => kind.toLowerCase() == 'deduct';
}

// LEDGER

class EarningsLedger {
  final String when;
  final String type;
  final String note;
  final double amount;

  EarningsLedger({
    required this.when,
    required this.type,
    required this.note,
    required this.amount,
  });

  factory EarningsLedger.fromJson(Map<String, dynamic> json) {
    return EarningsLedger(
      when: (json['when'] ?? json['date'] ?? json['createdAt'] ?? '')
          .toString(),
      type: (json['type'] ?? json['key'] ?? '-').toString(),
      note: (json['note'] ?? json['description'] ?? json['label'] ?? '-')
          .toString(),
      amount: EarningsModel._toDouble(json['amount']),
    );
  }
}

// EARNINGS PERIOD

class EarningsPeriod {
  final int year;
  final int month;
  final double overtimeHours;

  EarningsPeriod({
    required this.year,
    required this.month,
    required this.overtimeHours,
  });

  factory EarningsPeriod.fromJson(Map<String, dynamic> json) {
    return EarningsPeriod(
      year: int.tryParse(json['year']?.toString() ?? '') ?? 0,
      month: int.tryParse(json['month']?.toString() ?? '') ?? 0,
      overtimeHours: EarningsModel._toDouble(json['overtimeHours']),
    );
  }
}

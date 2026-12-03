class EarningsResponse {
  final bool success;
  final EarningsModel? data;

  EarningsResponse({required this.success, this.data});

  factory EarningsResponse.fromJson(Map<String, dynamic> json) {
    return EarningsResponse(
      success: json['success'] ?? false,
      data: json['data'] != null ? EarningsModel.fromJson(json['data']) : null,
    );
  }
}

class EarningsModel {
  final EmployeeDetails? employee;
  final EarningsPeriod? period;
  final double monthlySalary;
  final double overtime;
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
  final List<dynamic> ledger;

  EarningsModel({
    this.employee,
    this.period,
    required this.monthlySalary,
    required this.overtime,
    required this.bonus,
    required this.pf,
    required this.tax,
    required this.employeeTax,
    required this.leaveDeduction,
    required this.deductedTotal,
    required this.additions,
    required this.adjustments,
    required this.netPay,
    required this.components,
    required this.ledger,
  });

  factory EarningsModel.fromJson(Map<String, dynamic> json) {
    return EarningsModel(
      employee: json['employee'] != null
          ? EmployeeDetails.fromJson(json['employee'])
          : null,
      period: json['period'] != null
          ? EarningsPeriod.fromJson(json['period'])
          : null,
      monthlySalary: _toDouble(json['monthlySalary']),
      overtime: _toDouble(json['overtime']),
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
          .map((e) => EarningsComponent.fromJson(e))
          .toList(),
      ledger: json['ledger'] as List? ?? [],
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    return (value as num).toDouble();
  }
}

class EmployeeDetails {
  final String id;
  final String employeeCode;
  final double monthlySalary;
  final EmployeeUser? user;
  final bool pfEnabled;
  final bool taxEnabled;
  final bool employeeTaxEnabled;
  final bool overtimeEnabled;
  final bool bonusEnabled;
  final double overtimeRatePerHour;

  EmployeeDetails({
    required this.id,
    required this.employeeCode,
    required this.monthlySalary,
    this.user,
    required this.pfEnabled,
    required this.taxEnabled,
    required this.employeeTaxEnabled,
    required this.overtimeEnabled,
    required this.bonusEnabled,
    required this.overtimeRatePerHour,
  });

  factory EmployeeDetails.fromJson(Map<String, dynamic> json) {
    return EmployeeDetails(
      id: json['id'] ?? '',
      employeeCode: json['employeeCode'] ?? '',
      monthlySalary: EarningsModel._toDouble(json['monthlySalary']),
      user: json['user'] != null ? EmployeeUser.fromJson(json['user']) : null,
      pfEnabled: json['pfEnabled'] ?? false,
      taxEnabled: json['taxEnabled'] ?? false,
      employeeTaxEnabled: json['employeeTaxEnabled'] ?? false,
      overtimeEnabled: json['overtimeEnabled'] ?? false,
      bonusEnabled: json['bonusEnabled'] ?? false,
      overtimeRatePerHour: EarningsModel._toDouble(json['overtimeRatePerHour']),
    );
  }
}

class EmployeeUser {
  final String id;
  final String name;
  final String email;
  final String role;

  EmployeeUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory EmployeeUser.fromJson(Map<String, dynamic> json) {
    return EmployeeUser(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
    );
  }
}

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
      year: json['year'] ?? 0,
      month: json['month'] ?? 0,
      overtimeHours: EarningsModel._toDouble(json['overtimeHours']),
    );
  }
}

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
      key: json['key'] ?? '',
      label: json['label'] ?? '',
      amount: EarningsModel._toDouble(json['amount']),
      kind: json['kind'] ?? '',
      enabled: json['enabled'] ?? false,
    );
  }
}

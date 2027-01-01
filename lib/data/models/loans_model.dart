
/// The response schema for loans isn't documented, so a few likely key names
/// are accepted. Trim these once you've seen a real response.
dynamic _pick(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    if (j[k] != null) return j[k];
  }
  return null;
}

double? _num(dynamic v) => v == null ? null : double.tryParse('$v');

enum LoanType {
  loan('LOAN', 'Loan'),
  advance('ADVANCE', 'Salary advance');

  const LoanType(this.api, this.label);
  final String api;
  final String label;
}

class Installment {
  final int? month, year;
  final double? amount;
  final String status;

  Installment({this.month, this.year, this.amount, required this.status});

  bool get isPaid => status.toUpperCase() == 'PAID';

  factory Installment.fromJson(Map<String, dynamic> j) => Installment(
    month: _num(j['month'])?.toInt(),
    year: _num(j['year'])?.toInt(),
    amount: _num(_pick(j, ['amount', 'emiAmount'])),
    status: '${j['status'] ?? (j['paid'] == true ? 'PAID' : 'DUE')}',
  );
}

class Loan {
  final String id, type, status;
  final String? category;
  final double? principal, outstanding, interestRate, emiAmount;
  final int? tenureMonths;
  final List<Installment> schedule;

  Loan({
    required this.id,
    required this.type,
    required this.status,
    this.category,
    this.principal,
    this.outstanding,
    this.interestRate,
    this.emiAmount,
    this.tenureMonths,
    this.schedule = const [],
  });

  bool get isPast => const {'CLOSED', 'COMPLETED', 'PAID', 'REJECTED', 'CANCELLED'}
      .contains(status.toUpperCase());

  String get title =>
      category ?? (type == LoanType.loan.api ? 'Loan' : 'Salary advance');

  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
    id: '${j['id'] ?? j['_id']}',
    type: '${j['type'] ?? 'LOAN'}',
    status: '${j['status'] ?? ''}',
    category: j['category'] as String?,
    principal: _num(_pick(j, ['principal', 'loanAmount', 'amount'])),
    outstanding: _num(_pick(j, ['outstanding', 'outstandingAmount', 'balance'])),
    interestRate: _num(j['interestRate']),
    emiAmount: _num(_pick(j, ['emiAmount', 'emi'])),
    tenureMonths: _num(_pick(j, ['tenureMonths', 'tenure']))?.toInt(),
    schedule: ((_pick(j, ['schedule', 'installments', 'emis']) ?? []) as List)
        .map((e) => Installment.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}
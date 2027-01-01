num? _num(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  return num.tryParse(value.toString());
}

String _text(dynamic value) => value?.toString().trim() ?? '';
// for salary screen
class LoanItem {
  final String id;
  final String title;
  final String status;
  final num? amount;
  final num? emi;
  final num? outstanding;
  final int? tenure;
  final String startDate;
  final String reason;

  const LoanItem({
    required this.id,
    required this.title,
    required this.status,
    this.amount,
    this.emi,
    this.outstanding,
    this.tenure,
    this.startDate = '',
    this.reason = '',
  });

  factory LoanItem.fromJson(Map<String, dynamic> json) {
    return LoanItem(
      id: _text(json['id']),
      title: _text(json['loanType'] ?? json['type'] ?? json['name']),
      status: _text(json['status']).toUpperCase(),
      amount: _num(json['amount'] ?? json['principal'] ?? json['loanAmount']),
      emi: _num(json['emi'] ?? json['emiAmount'] ?? json['monthlyEmi']),
      outstanding: _num(
        json['outstanding'] ?? json['balance'] ?? json['remainingAmount'],
      ),
      tenure: _num(json['tenure'] ?? json['tenureMonths'])?.toInt(),
      startDate: _text(json['startDate'] ?? json['startMonth'] ?? json['createdAt']),
      reason: _text(json['reason'] ?? json['remarks'] ?? json['note']),
    );
  }
}

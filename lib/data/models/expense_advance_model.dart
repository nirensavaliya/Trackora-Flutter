class ExpenseAdvanceModel {
  final String id;
  final String advanceNumber;
  final String employeeId;
  final double amount;
  final String purpose;
  final String status;
  final String? decidedById;
  final DateTime? decidedAt;
  final String? decisionComment;
  final DateTime? paidOn;
  final String? paidMode;
  final String? paidReference;
  final double settledAmount;
  final double balance;
  final DateTime? createdAt;
  final String employeeName;
  final String employeeCode;

  ExpenseAdvanceModel({
    required this.id,
    required this.advanceNumber,
    required this.employeeId,
    required this.amount,
    required this.purpose,
    required this.status,
    this.decidedById,
    this.decidedAt,
    this.decisionComment,
    this.paidOn,
    this.paidMode,
    this.paidReference,
    required this.settledAmount,
    required this.balance,
    this.createdAt,
    required this.employeeName,
    required this.employeeCode,
  });

  factory ExpenseAdvanceModel.fromJson(Map<String, dynamic> json) {
    return ExpenseAdvanceModel(
      id: json['id']?.toString() ?? '',
      advanceNumber: json['advanceNumber']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      purpose: json['purpose']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      decidedById: json['decidedById']?.toString(),
      decidedAt: DateTime.tryParse(json['decidedAt']?.toString() ?? ''),
      decisionComment: json['decisionComment']?.toString(),
      paidOn: DateTime.tryParse(json['paidOn']?.toString() ?? ''),
      paidMode: json['paidMode']?.toString(),
      paidReference: json['paidReference']?.toString(),
      settledAmount: (json['settledAmount'] as num?)?.toDouble() ?? 0,
      balance: (json['balance'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      employeeName: json['employeeName']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString() ?? '',
    );
  }
}

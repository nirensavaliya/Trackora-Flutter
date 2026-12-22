
class ExpenseReceipt {
  final String url;
  final String name;

  const ExpenseReceipt({required this.url, required this.name});

  factory ExpenseReceipt.fromJson(Map<String, dynamic> json) {
    return ExpenseReceipt(
      url: json['key']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class ExpenseModel {
  final String id;
  final String employeeId;
  final String employeeCode;
  final String employeeName;
  final String categoryId;
  final String category;
  final String rawDate;
  final double amount;
  final String description;
  final String status;
  final List<ExpenseReceipt> receipts;
  final String? decisionComment;
  final String? paidRunId;
  final bool paidOutside;
  final String? paidOn;
  final String? paidMode;
  final String? paidReference;

  const ExpenseModel({
    required this.id,
    required this.employeeId,
    required this.employeeCode,
    required this.employeeName,
    required this.categoryId,
    required this.category,
    required this.rawDate,
    required this.amount,
    required this.description,
    required this.status,
    this.receipts = const [],
    this.decisionComment,
    this.paidRunId,
    this.paidOutside = false,
    this.paidOn,
    this.paidMode,
    this.paidReference,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] is Map ? json['employee'] as Map : {};
    final user = employee['user'] is Map ? employee['user'] as Map : {};
    final category = json['category'] is Map ? json['category'] as Map : {};
    final receipts = json['receipts'] is List ? json['receipts'] as List : [];

    return ExpenseModel(
      id: json['id']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      employeeCode: employee['employeeCode']?.toString() ?? '',
      employeeName: user['name']?.toString() ?? '',
      categoryId: json['categoryId']?.toString() ?? '',
      category: category['name']?.toString() ?? '',
      rawDate: json['date']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0,
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      receipts: receipts
          .whereType<Map>()
          .map((e) => ExpenseReceipt.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      decisionComment: json['decisionComment']?.toString(),
      paidRunId: json['paidRunId']?.toString(),
      paidOutside: json['paidOutside'] == true,
      paidOn: json['paidOn']?.toString(),
      paidMode: json['paidMode']?.toString(),
      paidReference: json['paidReference']?.toString(),
    );
  }

  /// dd/MM/yyyy for display
  String get date {
    final d = DateTime.tryParse(rawDate);
    if (d == null) return rawDate;
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  String get paidVia {
    if (paidOutside) return paidMode ?? 'Paid separately';
    if (paidRunId != null) return 'Salary';
    return '';
  }
}
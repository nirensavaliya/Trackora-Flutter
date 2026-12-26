import 'expense_model.dart';

// One row of /expenses/items.
// Note: `id` is the CLAIM id (the screen uses it for Cancel).
// Use `itemId` for the expense item itself.
class ExpenseItemModel extends ExpenseModel {
  final String itemId;
  final String title;
  final String merchant;
  final String billNumber;
  final String claimNumber;

  String get claimId => id;

  ExpenseItemModel.fromJson(Map<String, dynamic> json)
    : itemId = '${json['id'] ?? ''}',
      title = '${json['title'] ?? ''}',
      merchant = '${json['merchant'] ?? ''}',
      billNumber = '${json['billNumber'] ?? ''}',
      claimNumber = '${json['claim']?['claimNumber'] ?? ''}',
      super(
        id: '${json['claimId'] ?? json['claim']?['id'] ?? ''}',
        employeeId: '${json['employeeId'] ?? ''}',
        employeeCode: '',
        employeeName: '',
        categoryId: '${json['categoryId'] ?? ''}',
        category: '${json['category']?['name'] ?? ''}',
        rawDate: '${json['date'] ?? ''}',
        amount: double.tryParse('${json['amount']}') ?? 0,
        description: '${json['remark'] ?? json['title'] ?? ''}',
        status: '${json['claim']?['status'] ?? 'PENDING'}',
        receipts: (json['receipts'] as List? ?? [])
            .whereType<Map>()
            .map((r) => ExpenseReceipt.fromJson(Map<String, dynamic>.from(r)))
            .toList(),
      );
}

class Insurance {
  final String id;
  final String insuredName;
  final String relation;
  final String type;
  final String provider;
  final String policyNo;
  final num? amount;
  final DateTime? issueDate;
  final DateTime? expiryDate;

  const Insurance({
    this.id = '',
    this.insuredName = '',
    this.relation = '',
    this.type = '',
    this.provider = '',
    this.policyNo = '',
    this.amount,
    this.issueDate,
    this.expiryDate,
  });

  factory Insurance.fromJson(Map<String, dynamic> json) => Insurance(
    id: json['id']?.toString() ?? '',
    insuredName: json['insured_name']?.toString() ?? '',
    relation: json['relation']?.toString() ?? '',
    type: json['insurance_type']?.toString() ?? '',
    provider: json['insurance_provider']?.toString() ?? '',
    policyNo: json['policy_no']?.toString() ?? '',
    amount: num.tryParse(json['insured_amount']?.toString() ?? ''),
    issueDate: DateTime.tryParse(json['issue_date']?.toString() ?? ''),
    expiryDate: DateTime.tryParse(json['expiry_date']?.toString() ?? ''),
  );

  static String formatDate(DateTime? d) => d == null
      ? ''
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'insured_name': insuredName,
    'relation': relation,
    'insurance_type': type,
    'insurance_provider': provider,
    'policy_no': policyNo,
    'insured_amount': amount,
    'issue_date': formatDate(issueDate),
    'expiry_date': formatDate(expiryDate),
  };
}

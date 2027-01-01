class PastWork {
  final String id;
  final String companyName;
  final String designation;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String address;
  final String leavingReason;

  const PastWork({
    this.id = '',
    this.companyName = '',
    this.designation = '',
    this.fromDate,
    this.toDate,
    this.address = '',
    this.leavingReason = '',
  });

  factory PastWork.fromJson(Map<String, dynamic> json) => PastWork(
    id: json['id']?.toString() ?? '',
    companyName: json['company_name']?.toString() ?? '',
    designation: json['designation']?.toString() ?? '',
    fromDate: DateTime.tryParse(json['from_date']?.toString() ?? ''),
    toDate: DateTime.tryParse(json['to_date']?.toString() ?? ''),
    address: json['address']?.toString() ?? '',
    leavingReason: json['leaving_reason']?.toString() ?? '',
  );

  static String formatDate(DateTime? d) => d == null
      ? ''
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'company_name': companyName,
    'designation': designation,
    'from_date': formatDate(fromDate),
    'to_date': formatDate(toDate),
    'address': address,
    'leaving_reason': leavingReason,
  };
}


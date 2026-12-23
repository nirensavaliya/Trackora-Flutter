class ExperienceRecord {
  ExperienceRecord({
    this.id = '',
    this.companyName = '',
    this.designation = '',
    this.fromDate = '',
    this.toDate = '',
    this.address = '',
    this.leavingReason = '',
  });

  final String id;
  String companyName;
  String designation;
  String fromDate;
  String toDate;
  String address;
  String leavingReason;

  factory ExperienceRecord.fromJson(dynamic json) {
    if (json is! Map) return ExperienceRecord();
    String read(String key) => json[key]?.toString() ?? '';
    return ExperienceRecord(
      id: read('id'),
      companyName: read('company_name'),
      designation: read('designation'),
      fromDate: read('from_date'),
      toDate: read('to_date'),
      address: read('address'),
      leavingReason: read('leaving_reason'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_name': companyName.trim(),
      'designation': designation.trim(),
      'from_date': fromDate.trim(),
      'to_date': toDate.trim(),
      'address': address.trim(),
      'leaving_reason': leavingReason.trim(),
    };
  }
}

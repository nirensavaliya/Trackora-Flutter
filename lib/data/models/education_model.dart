class QualificationOption {
  const QualificationOption({required this.id, required this.name});

  final String id;
  final String name;
}

class EducationRecord {
  EducationRecord({
    this.id = '',
    this.qualification = '',
    this.institute = '',
    this.fromDate = '',
    this.toDate = '',
    this.percentageOrGrade = '',
    this.qualificationArea = '',
  });

  final String id;
  String qualification;
  String institute;
  String fromDate;
  String toDate;
  String percentageOrGrade;
  String qualificationArea;

  factory EducationRecord.fromJson(dynamic json) {
    if (json is! Map) return EducationRecord();
    String read(String key) => json[key]?.toString() ?? '';
    return EducationRecord(
      id: read('id'),
      qualification: read('qualification'),
      institute: read('institute'),
      fromDate: read('from_date'),
      toDate: read('to_date'),
      percentageOrGrade: read('percentage_or_grade'),
      qualificationArea: read('qualification_area'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'qualification': qualification.trim(),
      'institute': institute.trim(),
      'from_date': fromDate.trim(),
      'to_date': toDate.trim(),
      'percentage_or_grade': percentageOrGrade.trim(),
      'qualification_area': qualificationArea.trim(),
    };
  }
}

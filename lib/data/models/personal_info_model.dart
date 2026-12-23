class PersonalInfo {
  final String id;
  final String companyId;
  final String placeOfBirth;
  final String bloodGroup;
  final String maritalStatus;
  final String marriageDate; // yyyy-MM-dd
  final String nationality;
  final String religion;
  final String caste;
  final String fatherName;
  final String spouseName;
  final String identityMark;

  const PersonalInfo({
    this.id = '',
    this.companyId = '',
    this.placeOfBirth = '',
    this.bloodGroup = '',
    this.maritalStatus = '',
    this.marriageDate = '',
    this.nationality = '',
    this.religion = '',
    this.caste = '',
    this.fatherName = '',
    this.spouseName = '',
    this.identityMark = '',
  });

  factory PersonalInfo.fromJson(Map<String, dynamic> json) {
    String text(String key) => json[key]?.toString() ?? '';

    return PersonalInfo(
      id: text('id'),
      companyId: text('company_id'),
      placeOfBirth: text('place_of_birth'),
      bloodGroup: text('blood_group'),
      maritalStatus: text('marital_status'),
      marriageDate: text('marriage_date'),
      nationality: text('nationality'),
      religion: text('religion'),
      caste: text('caste'),
      fatherName: text('father_name'),
      spouseName: text('spouse_name'),
      identityMark: text('identity_mark'),
    );
  }

  Map<String, String> get _values => {
    'id': id,
    'company_id': companyId,
    'place_of_birth': placeOfBirth,
    'blood_group': bloodGroup,
    'marital_status': maritalStatus,
    'marriage_date': marriageDate,
    'nationality': nationality,
    'religion': religion,
    'caste': caste,
    'father_name': fatherName,
    'spouse_name': spouseName,
    'identity_mark': identityMark,
  };

  /// PATCH body. Khali field tabhi null jati hai jab pehle value thi
  Map<String, dynamic> toJson({PersonalInfo? previous}) {
    final body = <String, dynamic>{};
    _values.forEach((key, value) {
      final text = value.trim();
      if (text.isNotEmpty) {
        body[key] = text;
      } else if (previous?._values[key]?.isNotEmpty == true) {
        body[key] = null;
      }
    });
    return body;
  }

  PersonalInfo copyWith({
    String? placeOfBirth,
    String? bloodGroup,
    String? maritalStatus,
    String? marriageDate,
    String? nationality,
    String? religion,
    String? caste,
    String? fatherName,
    String? spouseName,
    String? identityMark,
  }) {
    return PersonalInfo(
      id: id,
      companyId: companyId,
      placeOfBirth: placeOfBirth ?? this.placeOfBirth,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      marriageDate: marriageDate ?? this.marriageDate,
      nationality: nationality ?? this.nationality,
      religion: religion ?? this.religion,
      caste: caste ?? this.caste,
      fatherName: fatherName ?? this.fatherName,
      spouseName: spouseName ?? this.spouseName,
      identityMark: identityMark ?? this.identityMark,
    );
  }
}
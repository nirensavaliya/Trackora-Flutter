class FamilyRelation {
  const FamilyRelation({required this.id, required this.name});

  final String id;
  final String name;
}

class FamilyMember {
  const FamilyMember({
    this.id = '',
    this.name = '',
    this.dob = '',
    this.gender = '',
    this.bloodGroup = '',
    this.relationId = '',
    this.profession = '',
    this.nationality = '',
    this.address = '',
    this.contactNo = '',
    this.pf = false,
    this.esic = false,
    this.gratuity = false,
  });

  final String id, name, dob, gender, bloodGroup, relationId;
  final String profession, nationality, address, contactNo;
  final bool pf, esic, gratuity;

  factory FamilyMember.fromJson(Map json) {
    String read(String key) => json[key]?.toString() ?? '';
    final date = read('date_of_birth');
    return FamilyMember(
      id: read('id'),
      name: read('name'),
      dob: date.length >= 10 ? date.substring(0, 10) : date,
      gender: read('gender'),
      bloodGroup: read('blood_group'),
      relationId: read('relation_id'),
      profession: read('profession'),
      nationality: read('nationality'),
      address: read('address'),
      contactNo: read('contact_no'),
      pf: json['is_pf_eligible'] == true,
      esic: json['is_esic_eligible'] == true,
      gratuity: json['is_gratuity_eligible'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    // API sample mein DOB ki key nahi thi, backend se confirm karein.
    if (dob.isNotEmpty) 'date_of_birth': dob,
    if (gender.isNotEmpty) 'gender': gender,
    'blood_group': bloodGroup,
    'relation_id': relationId,
    'profession': profession,
    'nationality': nationality,
    'address': address,
    'contact_no': contactNo,
    'is_pf_eligible': pf,
    'is_esic_eligible': esic,
    'is_gratuity_eligible': gratuity,
  };
}
class Relative {
  const Relative({
    this.id = '',
    this.name = '',
    this.relation = '',
    this.contactNo = '',
    this.occupation = '',
    this.city = '',
    this.address = '',
  });

  final String id, name, relation, contactNo, occupation, city, address;

  factory Relative.fromJson(Map json) {
    String read(String key) => json[key]?.toString() ?? '';
    return Relative(
      id: read('id'),
      name: read('relative_name'),
      relation: read('relation_name'),
      contactNo: read('contact_no'),
      occupation: read('occupation'),
      city: read('city_name'),
      address: read('address'),
    );
  }

  /// Add mein khali fields nahi jate. Edit mein jate hain taaki clear ho sakein.
  Map<String, dynamic> toJson() {
    final map = {
      'relative_name': name,
      'relation_name': relation,
      'contact_no': contactNo,
      'occupation': occupation,
      'city_name': city,
      'address': address,
    };
    if (id.isEmpty) map.removeWhere((_, value) => value.isEmpty);
    return map;
  }
}
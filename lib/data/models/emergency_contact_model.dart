class RelationOption {
  const RelationOption({required this.id, required this.name});

  final String id;
  final String name;
}

class EmergencyContact {
  EmergencyContact({
    this.name = '',
    this.email = '',
    this.mobile = '',
    this.address = '',
    this.relationId = '',
  });

  String name;
  String email;
  String mobile;
  String address;
  String relationId;

  factory EmergencyContact.fromJson(dynamic json) {
    if (json is! Map) return EmergencyContact();
    String read(String key) => json[key]?.toString() ?? '';
    return EmergencyContact(
      name: read('name'),
      email: read('email'),
      mobile: read('mobile'),
      address: read('address'),
      relationId: read('relation_id'),
    );
  }

  /// Khali fields nahi bheje jate, isliye khali contact {} banta hai.
  Map<String, dynamic> toJson() {
    final map = {
      'relation_id': relationId,
      'name': name.trim(),
      'email': email.trim(),
      // Screenshot mein in dono ki API key nahi dikhi, backend se confirm karein.
      'mobile': mobile.trim(),
      'address': address.trim(),
    };
    return map..removeWhere((_, value) => value.isEmpty);
  }
}
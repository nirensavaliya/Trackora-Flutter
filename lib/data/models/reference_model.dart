class ReferenceTypeOption {
  const ReferenceTypeOption({required this.id, required this.name});

  final String id;
  final String name;
}

class ReferenceBlock {
  ReferenceBlock({
    this.type = '',
    this.name = '',
    this.mobile = '',
    this.address = '',
  });

  String type;
  String name;
  String mobile;
  String address;

  factory ReferenceBlock.fromJson(dynamic json) {
    if (json is! Map) return ReferenceBlock();
    String read(String key) => json[key]?.toString() ?? '';
    return ReferenceBlock(
      type: read('reference_type'),
      name: read('reference_name'),
      mobile: read('reference_mobile_no'),
      address: read('reference_address'),
    );
  }

  Map<String, dynamic> toJson() {
    final map = {
      'reference_type': type.trim(),
      'reference_name': name.trim(),
      'reference_mobile_no': mobile.trim(),
      'reference_address': address.trim(),
    };
    map.removeWhere((_, value) => value.isEmpty);
    return map;
  }
}

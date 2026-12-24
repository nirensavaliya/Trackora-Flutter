class Branch {
  const Branch({
    required this.id,
    required this.name,
    required this.code,
    this.address,
    this.city,
    this.state,
    this.lat,
    this.lng,
    this.geoFenceRadiusMeters,
    this.ptState,
    required this.isDefault,
    required this.isActive,
    required this.employeeCount,
  });

  final String id;
  final String name;
  final String code;
  final String? address;
  final String? city;
  final String? state;
  final double? lat;
  final double? lng;
  final int? geoFenceRadiusMeters;
  final String? ptState;
  final bool isDefault;
  final bool isActive;
  final int employeeCount;

  factory Branch.fromJson(Map<String, dynamic> json) {
    final count = json['_count'];
    return Branch(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      address: _text(json['address']),
      city: _text(json['city']),
      state: _text(json['state']),
      lat: _double(json['lat']),
      lng: _double(json['lng']),
      geoFenceRadiusMeters: _int(json['geoFenceRadiusMeters']),
      ptState: _text(json['ptState']),
      isDefault: json['isDefault'] == true,
      isActive: json['isActive'] != false,
      employeeCount: count is Map
          ? _int(count['employees']) ?? 0
          : _int(json['employeeCount']) ?? 0,
    );
  }

  static String? _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty || text == 'null' ? null : text;
  }

  static double? _double(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }

  static int? _int(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }
}

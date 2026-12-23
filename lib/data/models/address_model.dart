class LocationOption {
  final String id;
  final String name;

  const LocationOption({required this.id, required this.name});
}

class AddressBlock {
  String name;
  String address;
  String pinCode;
  String mobileNo;
  String email;
  String countryId;
  String stateId;
  String cityId;

  AddressBlock({
    this.name = '',
    this.address = '',
    this.pinCode = '',
    this.mobileNo = '',
    this.email = '',
    this.countryId = '',
    this.stateId = '',
    this.cityId = '',
  });

  factory AddressBlock.fromJson(Map<String, dynamic>? json) {
    if (json == null) return AddressBlock();
    String text(String key) => json[key]?.toString() ?? '';
    return AddressBlock(
      name: text('name'),
      address: text('address'),
      pinCode: text('pin_code'),
      mobileNo: text('mobile_no'),
      email: text('email'),
      countryId: text('country_id'),
      stateId: text('state_id'),
      cityId: text('city_id'),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'address': address.trim(),
        'pin_code': pinCode.trim(),
        'mobile_no': mobileNo.trim(),
        'email': email.trim(),
        'country_id': countryId,
        'state_id': stateId,
        'city_id': cityId,
      };
}

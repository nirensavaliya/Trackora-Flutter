class HolidayModel {
  final String id;
  final String date; // yyyy-MM-dd
  final String name;

  const HolidayModel({
    required this.id,
    required this.date,
    required this.name,
  });

  factory HolidayModel.fromJson(Map<String, dynamic> json) {
    return HolidayModel(
      id: (json['id'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
    );
  }
}

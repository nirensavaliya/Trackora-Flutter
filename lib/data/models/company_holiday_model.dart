class CompanyHoliday {
  final String id;
  final String date; // "2026-12-25"
  final String name;
  final String? branchId; // null = All branches
  final String? branchName;
  final bool isOptional;

  const CompanyHoliday({
    required this.id,
    required this.date,
    required this.name,
    required this.isOptional,
    this.branchId,
    this.branchName,
  });

  factory CompanyHoliday.fromJson(Map<String, dynamic> json) {
    final branch = json['branch'] as Map?;
    return CompanyHoliday(
      id: json['id']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isOptional: json['isOptional'] == true,
      branchId: json['branchId']?.toString(),
      branchName: branch?['name']?.toString(),
    );
  }
}

class HolidayBranch {
  final String id;
  final String name;

  const HolidayBranch({required this.id, required this.name});

  factory HolidayBranch.fromJson(Map<String, dynamic> json) => HolidayBranch(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
  );
}
class ExitTaskModel {
  final String id;
  final String title;
  final String owner;
  final String status;
  final String? dueDate;
  final bool overdue;

  ExitTaskModel({
    required this.id,
    required this.title,
    required this.owner,
    required this.status,
    this.dueDate,
    required this.overdue,
  });

  factory ExitTaskModel.fromJson(Map<String, dynamic> json) {
    return ExitTaskModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      owner: json['owner']?.toString() ?? '-',
      status: json['status']?.toString() ?? 'OPEN',
      dueDate: json['dueDate']?.toString(),
      overdue: json['overdue'] == true,
    );
  }
}

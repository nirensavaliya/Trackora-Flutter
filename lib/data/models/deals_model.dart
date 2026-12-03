class DealsModel {
  final bool? success;
  final String? message;
  final List<DealData> data;

  DealsModel({this.success, this.message, this.data = const []});

  factory DealsModel.fromJson(Map<String, dynamic> json) {
    return DealsModel(
      success: json['success'],
      message: json['message'],
      data:
          (json['data'] as List<dynamic>?)
              ?.map((e) => DealData.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      'data': data.map((e) => e.toJson()).toList(),
    };
  }
}

class DealData {
  final String id;
  final String title;
  final num value;
  final String stage;
  final String? notes;
  final String? contactId;
  final String? assignedToId;

  DealData({
    required this.id,
    required this.title,
    required this.value,
    required this.stage,
    this.notes,
    this.contactId,
    this.assignedToId,
  });

  factory DealData.fromJson(Map<String, dynamic> json) {
    return DealData(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      value: num.tryParse(json['value']?.toString() ?? '') ?? 0,
      stage: json['stage']?.toString() ?? '',
      notes: json['notes']?.toString(),
      contactId: json['contactId']?.toString(),
      assignedToId: json['assignedToId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'value': value,
      'stage': stage,
      'notes': notes,
      'contactId': contactId,
      'assignedToId': assignedToId,
    };
  }
}

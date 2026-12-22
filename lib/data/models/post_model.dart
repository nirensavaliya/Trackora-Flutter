class PostModel {
  final String id;
  final String name;
  final String date;
  final String title;
  final String content;
  final String type;
  final bool acknowledgementRequired;
  bool acknowledged = false;

  // Local only until you have reaction and comment APIs
  final Map<String, int> reactions = {
    for (final e in ['👍', '❤️', '😂', '👏', '💡', '🤔']) e: 0,
  };
  final List<String> comments = [];

  PostModel({
    this.id = '',
    required this.name,
    required this.date,
    this.title = '',
    required this.content,
    this.type = 'organization',
    this.acknowledgementRequired = false,
  });

  String get initial => name
      .split(' ')
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  factory PostModel.fromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse(
      (json['publish_at'] ?? json['action_at'] ?? '').toString(),
    );

    return PostModel(
      id: (json['id'] ?? '').toString(),
      name: (json['publish_by'] ?? json['action_by'] ?? '').toString(),
      date: date == null ? '' : date.toLocal().toString().substring(0, 10),
      content: _plainText((json['post_description'] ?? '').toString()),
      type: (json['audience_type'] ?? 'organization').toString(),
    );
  }

  static String _plainText(String html) => html
      .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .trim();

  factory PostModel.fromAnnouncementJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse(
      (json['publish_at'] ?? json['publish_date'] ?? '').toString(),
    );

    return PostModel(
      id: (json['id'] ?? '').toString(),
      name: (json['publish_by'] ?? json['action_by'] ?? '').toString(),
      date: date == null ? '' : date.toLocal().toString().substring(0, 10),
      title: (json['announcement_title'] ?? '').toString(),
      content: _plainText((json['announcement_description'] ?? '').toString()),
      type: 'announcement',
      acknowledgementRequired: json['needs_acknowledgement'] == true,
    )..acknowledged = json['is_acknowledged'] == true;
  }
}

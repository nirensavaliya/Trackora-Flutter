class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    this.createdAt,
    this.category = '',
  });

  final String id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;
  final String category;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt'] ??
        json['created_at'] ??
        json['timestamp'] ??
        json['sentAt'];
    return AppNotification(
      id: (json['id'] ?? json['_id'] ?? json['notificationId'] ?? '').toString(),
      title: _firstText(json, const [
        'title',
        'subject',
        'heading',
        'typeLabel',
        'category',
      ], fallback: 'Notification'),
      body: _firstText(json, const [
        'body',
        'message',
        'text',
        'content',
        'description',
      ]),
      isRead: _readFlag(json),
      createdAt: DateTime.tryParse(created?.toString() ?? '')?.toLocal(),
      category: (json['category'] ?? json['type'] ?? '').toString(),
    );
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      category: category,
    );
  }

  String get timeLabel {
    final time = createdAt;
    if (time == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '${time.day} ${months[time.month - 1]} ${time.year} · $hour:$minute $period';
  }

  static String _firstText(
    Map<String, dynamic> json,
    List<String> keys, {
    String fallback = '',
  }) {
    for (final key in keys) {
      final value = json[key]?.toString().trim() ?? '';
      if (value.isNotEmpty && value != 'null') return value;
    }
    return fallback;
  }

  static bool _readFlag(Map<String, dynamic> json) {
    final read = json['read'] ?? json['isRead'] ?? json['is_read'];
    if (read is bool) return read;
    final raw = read?.toString().trim().toLowerCase() ?? '';
    if (raw == 'true' || raw == '1' || raw == 'read') return true;
    if (raw == 'false' || raw == '0' || raw == 'unread') return false;

    final readAt = json['readAt'] ?? json['read_at'];
    if (readAt != null && readAt.toString().trim().isNotEmpty) return true;

    final status = json['status']?.toString().trim().toUpperCase() ?? '';
    if (status == 'READ') return true;
    if (status == 'UNREAD') return false;
    return false;
  }
}

class NotificationListResult {
  const NotificationListResult({
    required this.items,
    required this.unreadCount,
  });

  final List<AppNotification> items;
  final int unreadCount;

  factory NotificationListResult.fromBody(dynamic body) {
    final root = body is Map ? Map<String, dynamic>.from(body) : <String, dynamic>{};
    final data = root['data'];
    final items = <AppNotification>[];
    int? unread;

    if (data is List) {
      items.addAll(_parseItems(data));
    } else if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final rawItems = map['items'] ?? map['notifications'] ?? map['list'];
      if (rawItems is List) items.addAll(_parseItems(rawItems));
      unread = _asInt(map['unreadCount'] ?? map['unread'] ?? map['unreadTotal']);
    } else if (root['items'] is List) {
      items.addAll(_parseItems(root['items'] as List));
    }

    unread ??= items.where((item) => !item.isRead).length;
    return NotificationListResult(items: items, unreadCount: unread < 0 ? 0 : unread);
  }

  static List<AppNotification> _parseItems(List raw) {
    return raw
        .whereType<Map>()
        .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.id.isNotEmpty || e.title.isNotEmpty)
        .toList();
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    return int.tryParse('$value');
  }
}

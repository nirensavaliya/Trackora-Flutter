// lib/features/helpdesk/models/helpdesk_ticket_model.dart

class HelpdeskTicketsResponse {
  final List<HelpdeskTicketModel> items;
  final int total;
  final int page;
  final int pageSize;

  HelpdeskTicketsResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  /// [json] is the full body: { success, data: { items, total, page, pageSize } }
  factory HelpdeskTicketsResponse.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final list = (data['items'] as List?) ?? [];
    return HelpdeskTicketsResponse(
      items: list
          .whereType<Map>()
          .map((e) => HelpdeskTicketModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      total: (data['total'] as num?)?.toInt() ?? 0,
      page: (data['page'] as num?)?.toInt() ?? 1,
      pageSize: (data['pageSize'] as num?)?.toInt() ?? 20,
    );
  }
}

class HelpdeskTicketModel {
  final String id;
  final int ticketNo;
  final String code;
  final String tenantId;
  final String employeeId;
  final String categoryId;
  final String subject;
  final String body;
  final List<dynamic> attachments;
  final String status; // OPEN, IN_PROGRESS, RESOLVED, CLOSED
  final String priority; // LOW, MEDIUM, HIGH, URGENT
  final String? assigneeUserId;
  final DateTime? slaDueAt;
  final DateTime? breachNotifiedAt;
  final DateTime? resolvedAt;
  final int? rating;
  final String? ratingComment;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool overdue;
  final TicketEmployee? employee;
  final TicketCategory? category;

  HelpdeskTicketModel({
    required this.id,
    required this.ticketNo,
    required this.code,
    required this.tenantId,
    required this.employeeId,
    required this.categoryId,
    required this.subject,
    required this.body,
    required this.attachments,
    required this.status,
    required this.priority,
    required this.assigneeUserId,
    required this.slaDueAt,
    required this.breachNotifiedAt,
    required this.resolvedAt,
    required this.rating,
    required this.ratingComment,
    required this.createdAt,
    required this.updatedAt,
    required this.overdue,
    required this.employee,
    required this.category,
  });

  factory HelpdeskTicketModel.fromJson(Map<String, dynamic> json) {
    DateTime? date(dynamic v) =>
        v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

    final ticketNo = (json['ticketNo'] as num?)?.toInt() ?? 0;

    return HelpdeskTicketModel(
      id: json['id']?.toString() ?? '',
      ticketNo: ticketNo,
      code: json['code']?.toString() ?? 'T-$ticketNo',
      tenantId: json['tenantId']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      categoryId: json['categoryId']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      attachments: (json['attachments'] as List?) ?? const [],
      status: json['status']?.toString() ?? 'OPEN',
      priority: json['priority']?.toString() ?? 'MEDIUM',
      assigneeUserId: json['assigneeUserId']?.toString(),
      slaDueAt: date(json['slaDueAt']),
      breachNotifiedAt: date(json['breachNotifiedAt']),
      resolvedAt: date(json['resolvedAt']),
      rating: (json['rating'] as num?)?.toInt(),
      ratingComment: json['ratingComment']?.toString(),
      createdAt: date(json['createdAt']),
      updatedAt: date(json['updatedAt']),
      overdue: json['overdue'] == true,
      employee: json['employee'] is Map
          ? TicketEmployee.fromJson(
              (json['employee'] as Map).cast<String, dynamic>(),
            )
          : null,
      category: json['category'] is Map
          ? TicketCategory.fromJson(
              (json['category'] as Map).cast<String, dynamic>(),
            )
          : null,
    );
  }

  // ---------- UI helpers (match what the screen already shows) ----------

  /// "IN_PROGRESS" -> "In progress"
  String get statusLabel {
    final s = status.replaceAll('_', ' ').toLowerCase();
    return s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
  }

  String get categoryName => category?.name ?? '-';

  String get requesterName => employee?.user?.name ?? '-';

  /// "21 Dec 2026"
  String get dueLabel {
    final d = slaDueAt;
    if (d == null) return '-';
    const m = [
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
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  }
}

class TicketEmployee {
  final String id;
  final String employeeCode;
  final TicketUser? user;

  TicketEmployee({required this.id, required this.employeeCode, this.user});

  factory TicketEmployee.fromJson(Map<String, dynamic> json) => TicketEmployee(
    id: json['id']?.toString() ?? '',
    employeeCode: json['employeeCode']?.toString() ?? '',
    user: json['user'] is Map
        ? TicketUser.fromJson((json['user'] as Map).cast<String, dynamic>())
        : null,
  );
}

class TicketUser {
  final String name;

  TicketUser({required this.name});

  factory TicketUser.fromJson(Map<String, dynamic> json) =>
      TicketUser(name: json['name']?.toString() ?? '');
}

class TicketCategory {
  final String id;
  final String name;
  final bool confidential;
  final int slaHours;

  TicketCategory({
    required this.id,
    required this.name,
    required this.confidential,
    required this.slaHours,
  });

  factory TicketCategory.fromJson(Map<String, dynamic> json) => TicketCategory(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    confidential: json['confidential'] == true,
    slaHours: (json['slaHours'] as num?)?.toInt() ?? 0,
  );
}

class HelpdeskAttachment {
  final String key;
  final String name;

  HelpdeskAttachment({required this.key, required this.name});

  factory HelpdeskAttachment.fromJson(
    Map<String, dynamic> json, {
    String? fallbackName,
  }) => HelpdeskAttachment(
    key: (json['key'] ?? json['id'] ?? json['path'] ?? '').toString(),
    name: (json['name'] ?? json['fileName'] ?? fallbackName ?? '').toString(),
  );

  Map<String, String> toJson() => {'key': key, 'name': name};
}

class HelpdeskComment {
  final String id;
  final String body;
  final bool internal;
  final String authorName;
  final DateTime? createdAt;

  HelpdeskComment({
    required this.id,
    required this.body,
    required this.internal,
    required this.authorName,
    required this.createdAt,
  });

  factory HelpdeskComment.fromJson(Map<String, dynamic> json) => HelpdeskComment(
    id: json['id']?.toString() ?? '',
    body: json['body']?.toString() ?? '',
    internal: json['internal'] == true,
    authorName: json['authorName']?.toString() ?? '',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal(),
  );
}

import 'package:dio/dio.dart' show Response, MultipartFile, FormData;
import 'package:flutter/foundation.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/api_service.dart';
import '../../../core/storage/local_storage.dart';
import '../../../data/models/helpdesk_agent.dart';
import '../../../data/models/helpdesk_ticket.dart';

class HelpdeskProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  // My tickets
  List<HelpdeskTicketModel> myTickets = [];
  bool myLoading = false;
  String? myError;
  int myTotal = 0;

  // Queue
  List<HelpdeskTicketModel> queueTickets = [];
  bool queueLoading = false;
  String? queueError;
  int queueTotal = 0;
  String? myEmployeeId;

  // Agents
  List<HelpdeskAgent> agents = [];
  bool agentsLoading = false;
  String? agentsError;

  // Categories
  List<HelpdeskCategory> categories = [];
  bool categoriesLoading = false;
  String? categoriesError;

  // Category ID -> assigned agent ID.
  // This cache lasts for the current provider/app session.
  final Map<String, String?> _assigneeCache = {};
  final Map<String, bool> _activeCache = {};

  // Agent ID -> agent name.
  final Map<String, String> _agentNameCache = {};

  static String? _statusParam(String label) {
    if (label.isEmpty || label.toLowerCase() == 'all') return null;
    return label.trim().toUpperCase().replaceAll(' ', '_');
  }

  String get _token =>
      GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

  Map<String, String> get _authHeader {
    final token = _token;
    return token.isEmpty ? {} : {'Authorization': 'Bearer $token'};
  }

  String _cleanId(String? id) => id?.trim() ?? '';

  dynamic _unwrap(Response res, String fallback) {
    final body = res.data;
    final code = res.statusCode ?? 0;

    final ok =
        code >= 200 && code < 300 && !(body is Map && body['success'] == false);

    if (!ok) {
      final message = body is Map ? body['message']?.toString() : null;
      final extra = body is Map ? (body['errors'] ?? body['details']) : null;
      final text = message == null || message.isEmpty ? fallback : message;

      debugPrint('HELPDESK API ERROR [$code]: ${res.data}');
      throw Exception(extra == null ? text : '$text ($extra)');
    }

    return body;
  }

  // ---------------------------------------------------------
  // TICKETS
  // ---------------------------------------------------------

  Future<HelpdeskTicketsResponse> _fetch({
    required String scope,
    String? status,
    String? priority,
    String? query,
    String? assignee,
    bool overdueOnly = false,
    int page = 1,
    int pageSize = 20,
  }) async {
    final statusValue = _statusParam(status ?? '');

    final params = <String, dynamic>{
      'scope': scope,
      'page': page,
      'pageSize': pageSize,
      if (statusValue != null) 'status': statusValue,
      if (priority != null && priority.isNotEmpty)
        'priority': priority.toUpperCase(),
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (assignee != null && assignee.isNotEmpty && assignee != 'Nobody')
        'assignee': assignee,
      if (overdueOnly) 'overdue': 'true',
    };

    final res = await _api.getRequest(
      ApiConstants.helpdeskTickets,
      queryParams: params,
      headers: _authHeader,
    );

    final body = res.data;

    if (body is! Map || body['success'] == false) {
      throw Exception(
        body is Map
            ? body['message'] ?? 'Failed to load tickets'
            : 'Failed to load tickets',
      );
    }

    return HelpdeskTicketsResponse.fromJson(Map<String, dynamic>.from(body));
  }

  Future<void> loadMyTickets({
    String status = 'All',
    String? query,
    int page = 1,
  }) async {
    myLoading = true;
    myError = null;
    notifyListeners();

    try {
      final result = await _fetch(
        scope: 'mine',
        status: status,
        query: query,
        page: page,
      );

      myTickets = result.items;
      myTotal = result.total;
    } catch (e) {
      myError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      myLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadQueueTickets({
    String status = 'All',
    String? query,
    bool overdueOnly = false,
    int page = 1, // this endpoint returns a plain list
  }) async {
    queueLoading = true;
    queueError = null;
    notifyListeners();

    try {
      // Find my employeeId, so my own tickets show "View"
      final mine = await _fetch(scope: 'mine', pageSize: 1);
      myEmployeeId = mine.items.isEmpty ? null : mine.items.first.employeeId;

      final res = await _api.getRequest(
        ApiConstants.helpdeskCenterTickets,
        queryParams: {'scope': 'all'},
        headers: _authHeader,
      );

      final body = _unwrap(res, 'Failed to load tickets');
      final data = body is Map ? body['data'] : null;
      if (data is! List) throw Exception('Unexpected ticket response');

      // Filter in the app, using the search, status and overdue controls
      final wanted = _statusParam(status);
      final q = query?.trim().toLowerCase() ?? '';

      queueTickets = data
          .whereType<Map>()
          .map((e) => _fromCenter(Map<String, dynamic>.from(e)))
          .where((t) =>
      (wanted == null || t.status == wanted) &&
          (!overdueOnly || t.overdue) &&
          (q.isEmpty ||
              '${t.code} ${t.subject} ${t.requesterName}'
                  .toLowerCase()
                  .contains(q)))
          .toList();
      queueTotal = queueTickets.length;
    } catch (e) {
      queueError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      queueLoading = false;
      notifyListeners();
    }
  }

  // Map the helpdesk-center fields to the existing ticket model
  HelpdeskTicketModel _fromCenter(Map<String, dynamic> json) =>
      HelpdeskTicketModel.fromJson({
        ...json,
        'employeeId': json['requesterId'],
        'employee': {
          'id': json['requesterId'],
          'user': {'name': json['requester']},
        },
        'category': {'id': json['categoryId'], 'name': json['category']},
        'overdue': json['slaState'] == 'BREACHED',
      });

  // The list has no description, so load it when a ticket is opened
  Future<HelpdeskTicketModel> loadTicketDetail(HelpdeskTicketModel t) async {
    final data = await loadTicketState(t.id);
    return HelpdeskTicketModel.fromJson({
      'code': t.code,
      'employee': {'user': {'name': t.requesterName}},
      'category': {'id': t.categoryId, 'name': t.categoryName},
      'overdue': t.overdue,
      ...data,
    });
  }

  Future<void> createTicket({
    required String categoryId,
    required String subject,
    required String body,
    String priority = 'MEDIUM',
    List<Map<String, String>> attachments = const [],
  }) async {
    final res = await _api.postRequest(
      ApiConstants.helpdeskTickets,
      data: {
        'categoryId': categoryId,
        'subject': subject,
        'body': body,
        'priority': priority,
        if (attachments.isNotEmpty) 'attachments': attachments,
      },
      headers: _authHeader,
    );

    _unwrap(res, 'Failed to create ticket');
  }
  Future<List<MapEntry<String, String>>> loadEmployees() async {
    final res = await _api.getRequest(
      ApiConstants.getEmployees,
      headers: _authHeader,
    );
    final body = _unwrap(res, 'Failed to load employees');
    final raw = body['data'];
    final list = raw is List ? raw : (raw?['items'] as List?) ?? const [];

    return list.whereType<Map>().map((e) {
      final name = e['name'] ??
          e['user']?['name'] ??
          '${e['firstName'] ?? ''} ${e['lastName'] ?? ''}'.trim();
      return MapEntry(e['id'].toString(), name.toString());
    }).toList();
  }

  Future<void> createTicketForEmployee({
    required String requesterId,
    required String categoryId,
    required String priority,
    required String subject,
    String description = '',
    List<Map<String, String>> attachments = const [],
  }) async {
    final res = await _api.postRequest(
      ApiConstants.helpdeskCenterTickets,
      data: {
        'requesterId': requesterId,
        'categoryId': categoryId,
        'priority': priority,
        'subject': subject,
        'body': description,
        if (attachments.isNotEmpty) 'attachments': attachments,
      },
      headers: _authHeader,
    );
    _unwrap(res, 'Failed to add ticket');
  }
  // ---------------------------------------------------------
  // AGENTS
  // ---------------------------------------------------------

  Future<void> loadAgents() async {
    if (agentsLoading) return;

    agentsLoading = true;
    agentsError = null;
    notifyListeners();

    try {
      final res = await _api.getRequest(
        ApiConstants.helpdeskAgents,
        headers: _authHeader,
      );

      final body = res.data;

      debugPrint('AGENTS RESPONSE [${res.statusCode}]: $body');

      if (body is! Map || body['success'] == false) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to load agents'
              : 'Failed to load agents',
        );
      }

      final raw = body['data'];

      final List list = raw is List
          ? raw
          : raw is Map && raw['items'] is List
          ? raw['items'] as List
          : [];

      final loadedAgents = list
          .whereType<Map>()
          .map(
            (item) => HelpdeskAgent.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((agent) => _cleanId(agent.id).isNotEmpty)
          .toList();

      agents = loadedAgents;

      for (final agent in agents) {
        _agentNameCache[_cleanId(agent.id)] = agent.name;
      }

      debugPrint('LOADED AGENTS: ${agents.length}');
      for (final agent in agents) {
        debugPrint('AGENT: ${agent.name} -> ${agent.id}');
      }
    } catch (e) {
      agentsError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('AGENTS ERROR: $agentsError');
    } finally {
      agentsLoading = false;
      notifyListeners();
    }
  }

  String agentName(String? id) {
    final agentId = _cleanId(id);
    if (agentId.isEmpty) return 'Nobody';

    for (final agent in agents) {
      if (_cleanId(agent.id) == agentId) return agent.name;
    }

    final cached = _agentNameCache[agentId];
    if (cached != null && cached.isNotEmpty) return cached;

    return agentsLoading ? 'Loading...' : 'Unknown';
  }

  // ---------------------------------------------------------
  // CATEGORIES
  // ---------------------------------------------------------

  Future<void> loadCategories() async {
    if (categoriesLoading) return;

    categoriesLoading = true;
    categoriesError = null;
    notifyListeners();

    try {
      final res = await _api.getRequest(
        ApiConstants.helpdeskCategories,
        queryParams: {'all': 1}, // add this line
        headers: _authHeader,
      );

      final body = res.data;

      debugPrint('CATEGORIES RESPONSE [${res.statusCode}]: $body');

      if (body is! Map || body['success'] == false) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to load categories'
              : 'Failed to load categories',
        );
      }

      final raw = body['data'];

      final List list = raw is List
          ? raw
          : raw is Map && raw['items'] is List
          ? raw['items'] as List
          : [];

      categories = list.whereType<Map>().map((item) {
        final json = Map<String, dynamic>.from(item);
        final id = _cleanId(json['id']?.toString());

        // Prefer an actual ID returned by the API.
        // If API omits it or returns null, use the session cache.
        final apiAssignee = json['defaultAssigneeUserId']?.toString();
        final cachedAssignee = _assigneeCache[id];

        final fallbackAssignee =
            apiAssignee != null && apiAssignee.trim().isNotEmpty
            ? apiAssignee.trim()
            : cachedAssignee;

        debugPrint(
          'CATEGORY ${json['name']} | '
          'ID: $id | API ASSIGNEE: $apiAssignee | '
          'CACHE ASSIGNEE: $cachedAssignee | '
          'FINAL: $fallbackAssignee',
        );

        return HelpdeskCategory.fromJson(
          json,
          fallbackAssigneeId: fallbackAssignee,
          fallbackActive: _activeCache[id],
        );
      }).toList();
    } catch (e) {
      categoriesError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('CATEGORIES ERROR: $categoriesError');
    } finally {
      categoriesLoading = false;
      notifyListeners();
    }
  }

  Future<void> createCategory({
    required String name,
    required int slaHours,
    String? defaultAssigneeUserId,
    bool confidential = false,
    List<String> viewerUserIds = const [],
    bool isActive = true,
  }) async {
    final selectedId = _cleanId(defaultAssigneeUserId);

    final data = <String, dynamic>{
      'name': name.trim(),
      'slaHours': slaHours,
      'defaultAssigneeUserId': selectedId.isEmpty ? null : selectedId,
      'confidential': confidential,
      'viewerUserIds': viewerUserIds,
      'isActive': isActive,
    };

    debugPrint('CREATE CATEGORY REQUEST: $data');

    final res = await _api.postRequest(
      ApiConstants.helpdeskCategories,
      data: data,
      headers: _authHeader,
    );

    final body = _unwrap(res, 'Failed to add category');

    debugPrint('CREATE CATEGORY RESPONSE: $body');

    final responseData = body is Map ? body['data'] : null;

    String? newId;

    if (responseData is Map) {
      newId = responseData['id']?.toString().trim();
    }

    if (newId != null && newId.isNotEmpty) {
      _assigneeCache[newId] = selectedId.isEmpty ? null : selectedId;
      _activeCache[newId] = isActive;

      debugPrint('CATEGORY CACHE SAVED: $newId -> $selectedId');
    } else {
      debugPrint(
        'WARNING: Create response did not return data.id. '
        'Assignee cannot be associated with the new category.',
      );
    }

    await loadCategories();
  }

  Future<void> updateCategory(
    String id, {
    required String name,
    required int slaHours,
    String? defaultAssigneeUserId,
    bool clearAssignee = false,
    bool confidential = false,
    List<String> viewerUserIds = const [],
    bool? isActive,
  }) async {
    final categoryId = id.trim();
    final selectedId = _cleanId(defaultAssigneeUserId);

    final data = <String, dynamic>{
      'name': name.trim(),
      'slaHours': slaHours,
      if (selectedId.isNotEmpty)
        'defaultAssigneeUserId': selectedId
      else if (clearAssignee)
        'defaultAssigneeUserId': null,
      'confidential': confidential,
      'viewerUserIds': viewerUserIds,
      if (isActive != null) 'isActive': isActive,
    };

    debugPrint('UPDATE CATEGORY ID: $categoryId');
    debugPrint('UPDATE CATEGORY REQUEST: $data');

    final res = await _api.patchRequest(
      ApiConstants.helpdeskCategoryById(categoryId),
      data: data,
      headers: _authHeader,
    );

    final body = _unwrap(res, 'Failed to update category');

    debugPrint('UPDATE CATEGORY RESPONSE: $body');

    if (selectedId.isNotEmpty) {
      _assigneeCache[categoryId] = selectedId;
    } else if (clearAssignee) {
      _assigneeCache[categoryId] = null;
    }

    if (isActive != null) {
      _activeCache[categoryId] = isActive;
    }

    await loadCategories();
  }

  // ---------------------------------------------------------
  // ATTACHMENTS
  // ---------------------------------------------------------

  Future<HelpdeskAttachment> uploadAttachment({
    required String path,
    required String fileName,
  }) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(path, filename: fileName),
    });

    final res = await _api.postRequest(
      ApiConstants.helpdeskAttachments,
      data: form,
      headers: _authHeader,
    );

    final body = _unwrap(res, 'Failed to upload attachment');

    final data = body is Map ? body['data'] : null;

    HelpdeskAttachment attachment;

    if (data is Map) {
      attachment = HelpdeskAttachment.fromJson(
        Map<String, dynamic>.from(data),
        fallbackName: fileName,
      );
    } else if (data is String && data.isNotEmpty) {
      attachment = HelpdeskAttachment(key: data, name: fileName);
    } else {
      throw Exception('Upload succeeded but no file key was returned');
    }

    if (attachment.key.isEmpty) {
      throw Exception('Upload returned an empty file key');
    }

    return attachment;
  }

  /// scope=mine holds only my tickets, so its employeeId is my employeeId.
  /// This does not depend on the screen's search or status filter.
  Future<bool> isOwnTicket(HelpdeskTicketModel ticket) async {
    final mine = await _fetch(scope: 'mine', pageSize: 1);
    return mine.items.isNotEmpty &&
        mine.items.first.employeeId == ticket.employeeId;
  }

  Future<void> updateTicket(String id, Map<String, dynamic> changes) async {
    final res = await _api.patchRequest(
      ApiConstants.helpdeskTicketById(id),
      data: changes,
      headers: _authHeader,
    );
    _unwrap(res, 'Failed to update ticket');
  }

  Future<HelpdeskComment> addComment(
    String ticketId, {
    required String body,
    bool internal = false,
  }) async {
    final res = await _api.postRequest(
      ApiConstants.helpdeskTicketComments(ticketId),
      data: {'body': body, 'internal': internal},
      headers: _authHeader,
    );

    final json = _unwrap(res, 'Failed to add comment');
    return HelpdeskComment.fromJson(
      Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Future<List<HelpdeskComment>> loadComments(String ticketId) async {
    final res = await _api.getRequest(
      ApiConstants.helpdeskTicketById(ticketId),
      headers: _authHeader,
    );

    final json = _unwrap(res, 'Failed to load comments');
    final list = (json['data']?['comments'] as List?) ?? const [];

    return list
        .whereType<Map>()
        .map((e) => HelpdeskComment.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> loadTicketState(String id) async {
    final res = await _api.getRequest(
      ApiConstants.helpdeskTicketById(id),
      headers: _authHeader,
    );
    final json = _unwrap(res, 'Failed to load ticket');
    return Map<String, dynamic>.from(json['data'] as Map);
  }

  /// action: 'close', 'reopen' or 'rate'
  Future<void> respondTicket(
    String id, {
    required String action,
    int? rating,
  }) async {
    final res = await _api.postRequest(
      ApiConstants.helpdeskTicketRespond(id),
      data: {'action': action, if (rating != null) 'rating': rating},
      headers: _authHeader,
    );
    _unwrap(res, 'Failed to update ticket');
  }
}

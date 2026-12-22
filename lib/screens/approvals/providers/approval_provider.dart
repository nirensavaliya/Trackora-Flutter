import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/approval_model.dart';

class ApprovalProvider extends ChangeNotifier {
  static const int _pageSize = 20;
  static const int _maxPages = 50;
  static const Duration _pollEvery = Duration(seconds: 25);

  static const filters = <(String, String)>[
    ('', 'All types'),
    ('LEAVE', 'Leave'),
    ('REGULARIZATION', 'Regularization'),
    ('ON_DUTY', 'On duty'),
    ('WFH', 'Work from home'),
    ('OVERTIME', 'Overtime'),
    ('REIMBURSEMENT', 'Reimbursement'),
  ];

  bool isLoading = false;
  String? actingId;
  String? errorMessage;
  String search = '';
  String module = '';
  List<ApprovalItem> _all = [];
  int total = 0;
  int inboxCount = 0;
  int _request = 0;
  int _countRequest = 0;
  bool _countLoading = false;
  Timer? _countTimer;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  List<ApprovalItem> get items {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all.where((item) {
      return item.requester.name.toLowerCase().contains(q) ||
          item.requester.employeeCode.toLowerCase().contains(q) ||
          item.title.toLowerCase().contains(q) ||
          item.reason.toLowerCase().contains(q);
    }).toList();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  Future<void> setModule(String value) async {
    if (module == value) return;
    module = value;
    await load();
  }

  Future<void> loadCount({bool quiet = false}) async {
    final headers = _headers;
    if (headers == null) return;
    if (_countLoading && quiet) return;

    final request = ++_countRequest;
    _countLoading = true;
    try {
      final response = await ApiService().getRequest(
        ApiConstants.approvalsInboxCount,
        headers: headers,
      );
      if (!quiet) {
        debugPrint('APPROVALS COUNT STATUS: ${response.statusCode}');
        debugPrint('APPROVALS COUNT BODY: ${response.data}');
      }

      final body = response.data;
      if (response.statusCode != 200 ||
          body is! Map ||
          body['success'] != true ||
          body['data'] is! Map) {
        return;
      }

      final data = Map<String, dynamic>.from(body['data'] as Map);
      final count = (data['count'] as num?)?.toInt() ?? 0;
      if (request != _countRequest) return;
      final next = count < 0 ? 0 : count;
      if (quiet) debugPrint('APPROVALS COUNT POLL: $next');
      if (next == inboxCount) return;
      inboxCount = next;
      notifyListeners();
    } catch (e) {
      debugPrint('APPROVALS COUNT ERROR: $e');
    } finally {
      if (request == _countRequest) _countLoading = false;
    }
  }

  void startCountPolling() {
    loadCount();
    _countTimer ??= Timer.periodic(_pollEvery, (_) {
      loadCount(quiet: true);
    });
  }

  void stopCountPolling() {
    _countTimer?.cancel();
    _countTimer = null;
  }

  void reset() {
    stopCountPolling();
    _countLoading = false;
    _all = [];
    total = 0;
    inboxCount = 0;
    search = '';
    module = '';
    actingId = null;
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }

  String _message(dynamic body, String fallback) {
    if (body is Map && body['message'] != null) {
      final message = body['message'].toString().trim();
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }

  Future<String?> decide({
    required String id,
    required bool approve,
    required String comment,
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (id.isEmpty) return 'Approval id missing';
    if (actingId != null) return 'Please wait';

    actingId = id;
    notifyListeners();

    final path = approve
        ? ApiConstants.approvalApprove(id)
        : ApiConstants.approvalReject(id);
    final payload = {'comment': comment};
    debugPrint('APPROVAL DECIDE REQUEST: $path $payload');

    try {
      final response = await ApiService().postRequest(
        path,
        headers: headers,
        data: payload,
      );
      debugPrint('APPROVAL DECIDE STATUS: ${response.statusCode}');
      debugPrint('APPROVAL DECIDE BODY: ${response.data}');

      final body = response.data;
      final ok = (response.statusCode == 200 || response.statusCode == 201) &&
          body is Map &&
          body['success'] == true;
      if (!ok) {
        return _message(
          body,
          approve ? 'Unable to approve request' : 'Unable to reject request',
        );
      }

      await load();
      await loadCount();
      return null;
    } catch (e) {
      debugPrint('APPROVAL DECIDE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      actingId = null;
      notifyListeners();
    }
  }

  Future<void> load() async {
    final headers = _headers;
    if (headers == null) {
      errorMessage = 'Please login again';
      notifyListeners();
      return;
    }

    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = <ApprovalItem>[];
      final seen = <String>{};
      var page = 1;
      var apiTotal = 0;

      while (page <= _maxPages) {
        final query = <String, dynamic>{
          'page': page,
          'pageSize': _pageSize,
          if (module.isNotEmpty) 'module': module,
        };
        final response = await ApiService().getRequest(
          ApiConstants.approvalsInbox,
          queryParams: query,
          headers: headers,
        );
        debugPrint('APPROVALS STATUS: ${response.statusCode}');
        debugPrint('APPROVALS QUERY: $query');
        debugPrint('APPROVALS BODY: ${response.data}');

        final body = response.data;
        if (response.statusCode != 200 ||
            body is! Map ||
            body['success'] != true ||
            body['data'] is! Map) {
          throw Exception(
            body is Map
                ? (body['message']?.toString() ?? 'Unable to load approvals')
                : 'Unable to load approvals',
          );
        }

        final data = Map<String, dynamic>.from(body['data'] as Map);
        final list = data['items'] as List? ?? [];
        var added = 0;
        for (final raw in list) {
          if (raw is! Map) continue;
          final item = ApprovalItem.fromJson(Map<String, dynamic>.from(raw));
          if (item.id.isEmpty || !seen.add(item.id)) continue;
          result.add(item);
          added++;
        }

        apiTotal = (data['total'] as num?)?.toInt() ?? result.length;
        debugPrint(
          'APPROVALS PAGE $page: got ${list.length}, loaded ${result.length}, total $apiTotal',
        );

        if (list.isEmpty || added == 0) break;
        if (result.length >= apiTotal) break;
        if (list.length < _pageSize) break;
        page++;
      }

      if (request != _request) return;
      _all = result;
      total = apiTotal;
      if (module.isEmpty && inboxCount != apiTotal) {
        inboxCount = apiTotal;
      }
    } catch (e) {
      if (request != _request) return;
      _all = [];
      total = 0;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('APPROVALS ERROR: $e');
    }

    if (request != _request) return;
    isLoading = false;
    notifyListeners();
  }
}

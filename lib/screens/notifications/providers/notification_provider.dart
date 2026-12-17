import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  static const int _pageSize = 50;

  bool isLoading = false;
  bool isMarking = false;
  String? errorMessage;
  List<AppNotification> items = [];
  int unreadCount = 0;
  int _request = 0;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
      'Content-Type': 'application/json',
    };
  }

  String _message(dynamic body, String fallback) {
    if (body is Map) {
      final error = body['error'];
      return body['message']?.toString() ??
          (error is Map ? error['message']?.toString() : error?.toString()) ??
          fallback;
    }
    return fallback;
  }

  Future<void> load() async {
    final headers = _headers;
    if (headers == null) return;

    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final loaded = <AppNotification>[];
      int? apiUnread;
      var page = 1;

      while (true) {
        final response = await ApiService().getRequest(
          ApiConstants.notifications,
          queryParams: {'page': page, 'pageSize': _pageSize},
          headers: headers,
        );
        debugPrint('NOTIFICATIONS STATUS: ${response.statusCode}');
        debugPrint('NOTIFICATIONS BODY: ${response.data}');

        final body = response.data;
        if (response.statusCode != 200 ||
            (body is Map && body['success'] == false)) {
          throw Exception(_message(body, 'Unable to load notifications'));
        }

        final parsed = NotificationListResult.fromBody(body);
        loaded.addAll(parsed.items);
        apiUnread ??= _apiUnread(body);

        final total = _total(body);
        if (parsed.items.isEmpty ||
            parsed.items.length < _pageSize ||
            (total != null && loaded.length >= total)) {
          break;
        }
        page++;
        if (page > 20) break;
      }

      if (request != _request) return;
      items = loaded;
      unreadCount = apiUnread ?? items.where((item) => !item.isRead).length;
      debugPrint(
        'NOTIFICATIONS COUNT: ${items.length} unread=$unreadCount',
      );
    } catch (e) {
      if (request != _request) return;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('NOTIFICATIONS ERROR: $e');
    }

    if (request != _request) return;
    isLoading = false;
    notifyListeners();
  }

  Future<String?> markRead(String id) async {
    if (id.isEmpty) return 'Notification id missing';
    if (isMarking) return 'Please wait';
    isMarking = true;
    notifyListeners();
    try {
      final error = await _postRead([
        {'ids': [id]},
        {'id': id},
        {'notificationIds': [id]},
      ]);
      if (error != null) return error;
      items = [
        for (final item in items)
          item.id == id ? item.copyWith(isRead: true) : item,
      ];
      unreadCount = items.where((item) => !item.isRead).length;
      notifyListeners();
      await load();
      return null;
    } finally {
      isMarking = false;
      notifyListeners();
    }
  }

  Future<String?> markAllRead() async {
    if (unreadCount == 0) return null;
    if (isMarking) return 'Please wait';
    isMarking = true;
    notifyListeners();
    try {
      final unreadIds = [
        for (final item in items)
          if (!item.isRead && item.id.isNotEmpty) item.id,
      ];
      final error = await _postRead([
        {'all': true},
        if (unreadIds.isNotEmpty) {'ids': unreadIds},
      ]);
      if (error != null) return error;
      items = [for (final item in items) item.copyWith(isRead: true)];
      unreadCount = 0;
      notifyListeners();
      await load();
      return null;
    } finally {
      isMarking = false;
      notifyListeners();
    }
  }

  Future<String?> _postRead(List<Map<String, dynamic>> payloads) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';

    String? lastError;
    for (final data in payloads) {
      try {
        debugPrint('NOTIFICATIONS READ REQUEST: $data');
        final response = await ApiService().postRequest(
          ApiConstants.notificationsRead,
          headers: headers,
          data: data,
        );
        debugPrint('NOTIFICATIONS READ STATUS: ${response.statusCode}');
        debugPrint('NOTIFICATIONS READ BODY: ${response.data}');

        final body = response.data;
        final ok = (response.statusCode == 200 || response.statusCode == 201) &&
            (body is! Map || body['success'] != false);
        if (ok) return null;
        lastError = _message(body, 'Unable to mark notification read');
        if (response.statusCode == 401 || response.statusCode == 403) {
          return lastError;
        }
      } on DioException catch (e) {
        lastError = _message(e.response?.data, 'Unable to mark notification read');
      } catch (e) {
        debugPrint('NOTIFICATIONS READ ERROR: $e');
        lastError = e.toString().replaceFirst('Exception: ', '');
      }
    }
    return lastError ?? 'Unable to mark notification read';
  }

  void reset() {
    items = [];
    unreadCount = 0;
    errorMessage = null;
    isLoading = false;
    isMarking = false;
    notifyListeners();
  }

  int? _apiUnread(dynamic body) {
    if (body is! Map) return null;
    final data = body['data'];
    if (data is! Map) return null;
    final value = data['unreadCount'] ?? data['unread'] ?? data['unreadTotal'];
    if (value == null) return null;
    return int.tryParse('$value');
  }

  int? _total(dynamic body) {
    if (body is! Map) return null;
    final data = body['data'];
    if (data is Map && data['total'] != null) {
      return int.tryParse('${data['total']}');
    }
    return null;
  }
}

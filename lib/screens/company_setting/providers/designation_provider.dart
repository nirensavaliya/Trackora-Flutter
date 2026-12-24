import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/designation_model.dart';


class DesignationProvider extends ChangeNotifier {
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';
  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  static const int _pageSize = 20;

  List<Designation> _items = [];
  String _query = '';
  bool isLoading = false;
  String? error;

  List<Designation> get items {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items.where((e) => e.name.toLowerCase().contains(q)).toList();
  }

  String get query => _query;

  void search(String value) {
    _query = value;
    notifyListeners();
  }

  /// Saare pages load karta hai, taaki search poori list par chale.
  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final all = <Designation>[];
      var page = 1;
      while (true) {
        final data = _data(
          await ApiService().getRequest(
            '${ApiConstants.designations}?page=$page&pageSize=$_pageSize',
            headers: _headers,
          ),
        );
        final list = (data['items'] as List? ?? [])
            .map((e) => Designation.fromJson(e as Map<String, dynamic>))
            .toList();
        all.addAll(list);

        final total = (data['total'] as num?)?.toInt() ?? all.length;
        if (list.isEmpty || all.length >= total) break;
        page++;
      }
      _items = all;
    } catch (e) {
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  /// Success par null, fail par error message.
  Future<String?> create(String name) async {
    try {
      final data = _data(
        await ApiService().postRequest(
          ApiConstants.designations,
          data: {'name': name},
          headers: _headers,
        ),
      );
      _items = [..._items, Designation.fromJson(data)];
      _sortAndNotify();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Future<String?> rename(Designation item, String name) async {
    try {
      final data = _data(
        await ApiService().patchRequest(
          '${ApiConstants.designations}/${item.id}',
          data: {'name': name},
          headers: _headers,
        ),
      );
      final updated = Designation.fromJson(
        data,
        fallbackCount: item.employeeCount,
      );
      _items = _items.map((e) => e.id == item.id ? updated : e).toList();
      _sortAndNotify();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Future<String?> delete(Designation item) async {
    try {
      _data(
        await ApiService().deleteRequest(
          '${ApiConstants.designations}/${item.id}',
          headers: _headers,
        ),
      );
      _items = _items.where((e) => e.id != item.id).toList();
      notifyListeners();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  void _sortAndNotify() {
    _items.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    notifyListeners();
  }

  /// Response check karke uska `data` return karta hai.
  Map<String, dynamic> _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    final failed = body is Map && body['success'] == false;

    if (code < 200 || code >= 300 || failed) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }

    final data = body is Map ? body['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  String? _serverMessage(dynamic body) {
    if (body is! Map) return null;
    final error = body['error'];
    final message = body['message'] ?? (error is Map ? error['message'] : error);
    return message?.toString();
  }

  String _message(Object e) {
    if (e is _ApiException) return e.message;
    debugPrint('DESIGNATION ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);

  final String message;
}
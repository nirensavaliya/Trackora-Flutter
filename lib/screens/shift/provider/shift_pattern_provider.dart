// lib/screens/shift/provider/shift_pattern_provider.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/shift_pattern_model.dart';

class ShiftPatternProvider extends ChangeNotifier {
  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  List<ShiftPattern> _all = [];
  String query = '';
  String? type; // null = All
  bool isLoading = false;
  String? error;
  bool _disposed = false;

  List<ShiftPattern> get items {
    final q = query.trim().toLowerCase();
    return _all
        .where((p) => type == null || p.patternType == type)
        .where((p) => p.name.toLowerCase().contains(q))
        .toList();
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void setType(String? value) {
    type = value;
    notifyListeners();
  }

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final data = _data(
        await ApiService().getRequest(
          ApiConstants.shiftPatterns,
          headers: _headers,
        ),
      );
      final list = data is Map ? data['items'] : data;
      _all = [for (final e in list as List) ShiftPattern.fromJson(e as Map)];
    } catch (e) {
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  ShiftPattern? byId(String id) {
    for (final p in _all) {
      if (p.id == id) return p;
    }
    return null;
  }

  String _url(String id) => '${ApiConstants.shiftPatterns}/$id';

  // These return null on success, else the error message.
  Future<String?> create(Map<String, dynamic> body) => _send(
    () => ApiService().postRequest(
      ApiConstants.shiftPatterns,
      data: body,
      headers: _headers,
    ),
  );

  Future<String?> update(String id, Map<String, dynamic> body) => _send(
    () => ApiService().patchRequest(_url(id), data: body, headers: _headers),
  );

  Future<String?> delete(String id) =>
      _send(() => ApiService().deleteRequest(_url(id), headers: _headers));

  Future<String?> assign(String id, List<String> ids, String from) => _send(
    () => ApiService().postRequest(
      '${_url(id)}/assign',
      data: {'employeeIds': ids, 'effectiveFrom': from},
      headers: _headers,
    ),
  );

  Future<String?> unassign(String id, String employeeId) => _send(
    () => ApiService().deleteRequest(
      '${_url(id)}/assign/$employeeId',
      headers: _headers,
    ),
  );

  Future<String?> _send(Future<dynamic> Function() call) async {
    try {
      _data(await call());
    } catch (e) {
      return _message(e);
    }
    await load();
    return null;
  }

  Future<List<Map>> _list(String path) async {
    try {
      final data = _data(
        await ApiService().getRequest(path, headers: _headers),
      );
      final list = data is Map ? data['items'] : data;
      return [for (final e in list as List) e as Map];
    } catch (e) {
      throw _message(e);
    }
  }

  Future<List<Map>> assigned(String id) => _list('${_url(id)}/employees');

  Future<List<Map>> allEmployees() => _list(ApiConstants.employees);

  dynamic _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 || code >= 300 || body is! Map || body['success'] == false) {
      throw Exception(
        (body is Map ? body['message'] : null) ?? 'Something went wrong',
      );
    }
    return body['data'];
  }

  String _message(Object e) {
    debugPrint('SHIFT PATTERN ERROR = $e');
    if (e is DioException) {
      final body = e.response?.data;
      if (body is Map && body['message'] != null) return '${body['message']}';
      return 'Something went wrong. Please try again.';
    }
    return '$e'.replaceFirst('Exception: ', '');
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

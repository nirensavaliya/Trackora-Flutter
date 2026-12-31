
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

  /// Returns null on success, else the error message.
  Future<String?> create(Map<String, dynamic> body) async {
    try {
      _data(
        await ApiService().postRequest(
          ApiConstants.shiftPatterns,
          data: body,
          headers: _headers,
        ),
      );
    } catch (e) {
      return _message(e);
    }
    await load();
    return null;
  }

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
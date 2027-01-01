import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../../core/constants/api_service.dart';
import '../../../core/storage/local_storage.dart';
import '../../../data/models/insurance_model.dart';

class InsuranceProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<Insurance> items = [];
  bool isLoading = false;
  bool isSaving = false;
  String? loadError;
  String? deletingId;
  bool _disposed = false;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();

    if (token == null || token.isEmpty) return null;

    return {'Authorization': 'Bearer $token', 'accept': 'application/json'};
  }

  Future<void> fetch() async {
    isLoading = true;
    loadError = null;
    notifyListeners();

    try {
      final headers = _headers;

      if (headers == null) {
        throw Exception('Please login again');
      }

      final res = await _api.getRequest(
        ApiConstants.insuranceDetailsList,
        headers: headers,
      );

      _check(res);

      final data = res.data['data'];
      final list = data is Map ? data['items'] : data;

      items = (list as List? ?? [])
          .map((e) => Insurance.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      loadError = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  // Returns null on success, otherwise the error message.
  Future<String?> save(Insurance item) async {
    if (isSaving) return 'Already saving';

    final headers = _headers;

    if (headers == null) return 'Please login again';

    isSaving = true;
    notifyListeners();

    String? error;

    try {
      final res = item.id.isEmpty
          ? await _api.postRequest(
              ApiConstants.insuranceDetails,
              data: item.toJson(),
              headers: headers,
            )
          : await _api.patchRequest(
              ApiConstants.insuranceDetailsById(item.id),
              data: item.toJson(),
              headers: headers,
            );

      _check(res);

      await fetch();
    } catch (e) {
      error = _message(e);
    }

    isSaving = false;
    notifyListeners();

    return error;
  }

  Future<String?> delete(String id) async {
    if (deletingId != null) {
      return 'Another delete is in progress';
    }

    final headers = _headers;

    if (headers == null) return 'Please login again';

    deletingId = id;
    notifyListeners();

    String? error;

    try {
      final res = await _api.deleteRequest(
        ApiConstants.insuranceDetailsById(id),
        headers: headers,
      );

      _check(res);

      items = items.where((e) => e.id != id).toList();
    } catch (e) {
      error = _message(e);
    }

    deletingId = null;
    notifyListeners();

    return error;
  }

  void _check(Response res) {
    final code = res.statusCode ?? 0;
    final body = res.data;

    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      throw Exception(
        (body is Map ? body['message'] : null) ?? 'Request failed ($code)',
      );
    }
  }

  String _message(Object e) {
    if (e is DioException) {
      final body = e.response?.data;

      return (body is Map ? body['message']?.toString() : null) ??
          'Network error. Please try again.';
    }

    return e.toString().replaceFirst('Exception: ', '');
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

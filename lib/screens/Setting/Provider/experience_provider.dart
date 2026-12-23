import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/experience_model.dart';

class ExperienceProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  bool isDeleting = false;
  String? errorMessage;
  List<ExperienceRecord> records = [];

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  String _message(dynamic body, String fallback) {
    if (body is Map) {
      final message = body['message']?.toString().trim() ?? '';
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }

  String _clean(Object e) => e.toString().replaceFirst('Exception: ', '');

  bool _ok(int? code, dynamic body) {
    final status = code ?? 0;
    if (status != 200 && status != 201) return false;
    if (body is Map && body['success'] == false) return false;
    return true;
  }

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final headers = _headers;
      if (headers == null) throw Exception('Please login again');
      final response = await ApiService().getRequest(
        ApiConstants.pastWorkEmploymentList,
        headers: headers,
      );
      debugPrint('EXPERIENCE LIST STATUS: ${response.statusCode}');
      debugPrint('EXPERIENCE LIST BODY: ${response.data}');
      final body = response.data;
      if (response.statusCode != 200 || body is! Map || body['data'] is! List) {
        throw Exception(_message(body, 'Unable to load experience'));
      }
      records = [
        for (final item in body['data'] as List)
          ExperienceRecord.fromJson(item),
      ];
    } catch (e) {
      errorMessage = _clean(e);
      debugPrint('EXPERIENCE LIST ERROR: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> add(ExperienceRecord record) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSaving) return 'Experience is already saving';

    isSaving = true;
    notifyListeners();
    try {
      final response = await ApiService().postRequest(
        ApiConstants.pastWorkEmployment,
        data: record.toJson(),
        headers: headers,
      );
      debugPrint('EXPERIENCE SAVE STATUS: ${response.statusCode}');
      debugPrint('EXPERIENCE SAVE BODY: ${response.data}');
      if (!_ok(response.statusCode, response.data)) {
        return _message(response.data, 'Unable to save experience');
      }
      await _reload(headers);
      return null;
    } catch (e) {
      debugPrint('EXPERIENCE SAVE ERROR: $e');
      return _clean(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> update(ExperienceRecord record) async {
    return 'Edit experience API is not available yet';
  }

  Future<String?> delete(String id) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (id.trim().isEmpty) return 'Experience id is missing';
    if (isDeleting) return 'Experience is already deleting';

    isDeleting = true;
    notifyListeners();
    try {
      final response = await ApiService().deleteRequest(
        ApiConstants.pastWorkEmploymentById(id),
        headers: headers,
      );
      debugPrint('EXPERIENCE DELETE STATUS: ${response.statusCode}');
      debugPrint('EXPERIENCE DELETE BODY: ${response.data}');
      if (!_ok(response.statusCode, response.data)) {
        return _message(response.data, 'Unable to delete experience');
      }
      records = records.where((item) => item.id != id).toList();
      return null;
    } catch (e) {
      debugPrint('EXPERIENCE DELETE ERROR: $e');
      return _clean(e);
    } finally {
      isDeleting = false;
      notifyListeners();
    }
  }

  Future<void> _reload(Map<String, String> headers) async {
    final response = await ApiService().getRequest(
      ApiConstants.pastWorkEmploymentList,
      headers: headers,
    );
    debugPrint('EXPERIENCE LIST STATUS: ${response.statusCode}');
    debugPrint('EXPERIENCE LIST BODY: ${response.data}');
    final body = response.data;
    if (response.statusCode != 200 || body is! Map || body['data'] is! List) {
      return;
    }
    records = [
      for (final item in body['data'] as List) ExperienceRecord.fromJson(item),
    ];
  }
}

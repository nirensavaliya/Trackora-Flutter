import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/education_model.dart';

class EducationProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  bool isDeleting = false;
  String? errorMessage;
  List<EducationRecord> records = [];

  /// Values match the education API samples (`diploma`, `iti`).
  static const qualifications = [
    QualificationOption(id: 'ssc', name: 'SSC'),
    QualificationOption(id: 'hsc', name: 'HSC'),
    QualificationOption(id: 'iti', name: 'ITI'),
    QualificationOption(id: 'diploma', name: 'Diploma'),
    QualificationOption(id: 'graduate', name: 'Graduate'),
    QualificationOption(id: 'postgraduate', name: 'Post Graduate'),
    QualificationOption(id: 'doctorate', name: 'Doctorate'),
  ];

  String qualificationLabel(String value) {
    for (final option in qualifications) {
      if (option.id == value) return option.name;
    }
    return value;
  }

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
        ApiConstants.educationDetailList,
        headers: headers,
      );
      debugPrint('EDUCATION LIST STATUS: ${response.statusCode}');
      debugPrint('EDUCATION LIST BODY: ${response.data}');
      final body = response.data;
      if (response.statusCode != 200 || body is! Map || body['data'] is! List) {
        throw Exception(_message(body, 'Unable to load education'));
      }
      records = [
        for (final item in body['data'] as List) EducationRecord.fromJson(item),
      ];
    } catch (e) {
      errorMessage = _clean(e);
      debugPrint('EDUCATION LIST ERROR: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> add(EducationRecord record) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSaving) return 'Education is already saving';

    isSaving = true;
    notifyListeners();
    try {
      final response = await ApiService().postRequest(
        ApiConstants.educationDetail,
        data: record.toJson(),
        headers: headers,
      );
      debugPrint('EDUCATION SAVE STATUS: ${response.statusCode}');
      debugPrint('EDUCATION SAVE BODY: ${response.data}');
      if (!_ok(response.statusCode, response.data)) {
        return _message(response.data, 'Unable to save education');
      }
      await _reload(headers);
      return null;
    } catch (e) {
      debugPrint('EDUCATION SAVE ERROR: $e');
      return _clean(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> delete(String id) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (id.trim().isEmpty) return 'Education id is missing';
    if (isDeleting) return 'Education is already deleting';

    isDeleting = true;
    notifyListeners();
    try {
      final response = await ApiService().deleteRequest(
        ApiConstants.educationDetailById(id),
        headers: headers,
      );
      debugPrint('EDUCATION DELETE STATUS: ${response.statusCode}');
      debugPrint('EDUCATION DELETE BODY: ${response.data}');
      if (!_ok(response.statusCode, response.data)) {
        return _message(response.data, 'Unable to delete education');
      }
      records = records.where((item) => item.id != id).toList();
      return null;
    } catch (e) {
      debugPrint('EDUCATION DELETE ERROR: $e');
      return _clean(e);
    } finally {
      isDeleting = false;
      notifyListeners();
    }
  }

  Future<void> _reload(Map<String, String> headers) async {
    final response = await ApiService().getRequest(
      ApiConstants.educationDetailList,
      headers: headers,
    );
    debugPrint('EDUCATION LIST STATUS: ${response.statusCode}');
    debugPrint('EDUCATION LIST BODY: ${response.data}');
    final body = response.data;
    if (response.statusCode != 200 || body is! Map || body['data'] is! List) {
      return;
    }
    records = [
      for (final item in body['data'] as List) EducationRecord.fromJson(item),
    ];
  }
}

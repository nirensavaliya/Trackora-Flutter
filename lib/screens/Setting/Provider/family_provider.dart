import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/family_model.dart';

class FamilyProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  bool isDeleting = false;
  String? errorMessage;
  List<FamilyMember> members = [];
  List<FamilyRelation> relations = [];

  Map<String, String> get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) throw Exception('Please login again');
    return {'Authorization': 'Bearer $token', 'accept': 'application/json'};
  }

  String relationName(String id) {
    for (final r in relations) {
      if (r.id == id) return r.name;
    }
    return '-';
  }

  String _clean(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _check(dynamic response, String fallback) {
    final code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      final message = body is Map ? body['message']?.toString() ?? '' : '';
      throw Exception(message.isEmpty ? fallback : message);
    }
  }

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    members = [];
    notifyListeners();
    try {
      final response = await ApiService().getRequest(
        ApiConstants.relationOptions,
        headers: _headers,
      );
      _check(response, 'Unable to load relations');
      relations = [
        for (final item in response.data['data'] as List)
          FamilyRelation(
            id: item['value'].toString(),
            name: item['label'].toString(),
          ),
      ];
      await _fetch();
    } catch (e) {
      errorMessage = _clean(e);
      debugPrint('FAMILY LOAD ERROR: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetch() async {
    final response = await ApiService().getRequest(
      ApiConstants.familyList,
      headers: _headers,
    );
    _check(response, 'Unable to load family details');
    members = [
      for (final item in response.data['data'] as List)
        FamilyMember.fromJson(item as Map),
    ];
  }

  /// id khali ho to add (POST), warna update (PATCH).
  Future<String?> save(FamilyMember member) async {
    if (isSaving) return 'Already saving';
    isSaving = true;
    notifyListeners();
    try {
      final response = member.id.isEmpty
          ? await ApiService().postRequest(
              ApiConstants.familyDetails,
              data: member.toJson(),
              headers: _headers,
            )
          : await ApiService().patchRequest(
              ApiConstants.familyDetail(member.id),
              data: member.toJson(),
              headers: _headers,
            );
      _check(response, 'Unable to save family member');
      await _refresh();
      return null;
    } catch (e) {
      debugPrint('FAMILY SAVE ERROR: $e');
      return _clean(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> delete(String id) async {
    if (id.trim().isEmpty) return 'Family member id is missing';
    if (isDeleting) return 'Already deleting';
    isDeleting = true;
    notifyListeners();
    try {
      final response = await ApiService().deleteRequest(
        ApiConstants.familyDetail(id),
        headers: _headers,
      );
      debugPrint('FAMILY DELETE STATUS: ${response.statusCode}');
      debugPrint('FAMILY DELETE BODY: ${response.data}');
      _check(response, 'Unable to delete family member');
      members = members.where((m) => m.id != id).toList();
      return null;
    } catch (e) {
      debugPrint('FAMILY DELETE ERROR: $e');
      final data = e is DioException ? e.response?.data : null;
      final message = data is Map
          ? data['message']?.toString().trim() ?? ''
          : '';
      if (message.isNotEmpty) return message;
      return _clean(e);
    } finally {
      isDeleting = false;
      notifyListeners();
    }
  }

  // Save ho chuka hai, list refresh fail ho to bhi save ko error na dikhayein.
  Future<void> _refresh() async {
    try {
      await _fetch();
    } catch (e) {
      errorMessage = _clean(e);
      members = [];
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/relatives_model.dart';

class RelativeProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  bool isDeleting = false;
  String? errorMessage;
  List<Relative> relatives = [];

  Map<String, String> get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) throw Exception('Please login again');
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  String _clean(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _check(dynamic response, String fallback) {
    final code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 || code >= 300 || (body is Map && body['success'] == false)) {
      final message = body is Map ? body['message']?.toString() ?? '' : '';
      throw Exception(message.isEmpty ? fallback : message);
    }
  }

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    relatives = [];
    notifyListeners();
    try {
      await _fetch();
    } catch (e) {
      errorMessage = _clean(e);
      debugPrint('RELATIVE LOAD ERROR: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetch() async {
    final response = await ApiService().getRequest(
      ApiConstants.relativeList,
      headers: _headers,
    );
    _check(response, 'Unable to load relatives');
    relatives = [
      for (final item in response.data['data'] as List)
        Relative.fromJson(item as Map),
    ];
  }

  /// id khali ho to add (POST), warna update (PATCH).
  Future<String?> save(Relative relative) async {
    if (isSaving) return 'Already saving';
    isSaving = true;
    notifyListeners();
    try {
      final response = relative.id.isEmpty
          ? await ApiService().postRequest(
        ApiConstants.relativeDetails,
        data: relative.toJson(),
        headers: _headers,
      )
          : await ApiService().patchRequest(
        ApiConstants.relativeDetail(relative.id),
        data: relative.toJson(),
        headers: _headers,
      );
      _check(response, 'Unable to save relative');
      // Save ho chuka hai, refresh fail ho to save ko error na dikhayein.
      try {
        await _fetch();
      } catch (e) {
        errorMessage = _clean(e);
        relatives = [];
      }
      return null;
    } catch (e) {
      debugPrint('RELATIVE SAVE ERROR: $e');
      return _clean(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> delete(String id) async {
    if (isDeleting) return 'Already deleting';
    isDeleting = true;
    notifyListeners();
    try {
      final response = await ApiService().deleteRequest(
        ApiConstants.relativeDetail(id),
        headers: _headers,
      );
      _check(response, 'Unable to delete relative');
      relatives = relatives.where((r) => r.id != id).toList();
      return null;
    } catch (e) {
      debugPrint('RELATIVE DELETE ERROR: $e');
      return _clean(e);
    } finally {
      isDeleting = false;
      notifyListeners();
    }
  }
}
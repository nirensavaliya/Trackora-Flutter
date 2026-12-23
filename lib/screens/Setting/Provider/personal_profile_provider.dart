import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/personal_info_model.dart';

class PersonalInfoProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;
  PersonalInfo? info; // null = abhi load nahi hua
  int _request = 0;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  void reset() {
    _request++;
    info = null;
    errorMessage = null;
    isLoading = false;
    isSaving = false;
    notifyListeners();
  }

  Future<void> load() async {
    final headers = _headers;
    if (headers == null) {
      errorMessage = 'Please login again';
      notifyListeners();
      return;
    }

    final request = ++_request;
    info = null;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.personalInformation,
        headers: headers,
      );
      debugPrint('PERSONAL INFO STATUS: ${response.statusCode}');
      debugPrint('PERSONAL INFO BODY: ${response.data}');
      if (request != _request) return;

      final body = response.data;
      if (response.statusCode != 200 || body is! Map) {
        throw Exception('Unable to load personal information');
      }
      // naye employee ka data null ho sakta hai
      final data = body['data'];
      info = PersonalInfo.fromJson(
        data is Map ? Map<String, dynamic>.from(data) : {},
      );
    } catch (e) {
      if (request != _request) return;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('PERSONAL INFO ERROR: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  /// Success par null, warna error message
  Future<String?> save(PersonalInfo updated) async {
    final headers = _headers;
    final current = info;
    if (headers == null) return 'Please login again';
    if (current == null || isSaving) return 'Please wait';

    isSaving = true;
    notifyListeners();
    final request = _request;
    String? error;

    try {
      final payload = updated.toJson(previous: current);
      final response = await ApiService().patchRequest(
        ApiConstants.personalInformation,
        data: payload,
        headers: headers,
      );
      debugPrint('PERSONAL SAVE STATUS: ${response.statusCode}');
      debugPrint('PERSONAL SAVE BODY: ${response.data}');

      final status = response.statusCode ?? 0;
      final body = response.data;
      if (status < 200 || status >= 300) {
        error = body is Map
            ? (body['message']?.toString() ?? 'Unable to save')
            : 'Unable to save';
      } else if (request == _request) {
        info = updated;
      }
    } catch (e) {
      error = 'Unable to save. Please try again';
      debugPrint('PERSONAL SAVE ERROR: $e');
    }

    isSaving = false;
    notifyListeners();
    return error;
  }
}
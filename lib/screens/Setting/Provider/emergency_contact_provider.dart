import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/emergency_contact_model.dart';

class EmergencyContactProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  bool isLoaded = false;
  bool saved = false;
  String? errorMessage;

  EmergencyContact primary = EmergencyContact();
  EmergencyContact secondary = EmergencyContact();
  List<RelationOption> relations = [];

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

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    isLoaded = false;
    saved = false;
    errorMessage = null;
    primary = EmergencyContact();
    secondary = EmergencyContact();
    notifyListeners();

    try {
      final headers = _headers;
      if (headers == null) throw Exception('Please login again');
      await _loadRelations(headers);
      await _loadContacts(headers);
      isLoaded = true;
    } catch (e) {
      errorMessage = _clean(e);
      debugPrint('EMERGENCY LOAD ERROR: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadRelations(Map<String, String> headers) async {
    final response = await ApiService().getRequest(
      ApiConstants.relationOptions,
      headers: headers,
    );
    final body = response.data;
    if (response.statusCode != 200 || body is! Map || body['data'] is! List) {
      throw Exception(_message(body, 'Unable to load relations'));
    }
    relations = [
      for (final item in body['data'] as List)
        if (item is Map && item['value'] != null)
          RelationOption(
            id: item['value'].toString(),
            name: item['label']?.toString() ?? '',
          ),
    ];
  }

  Future<void> _loadContacts(Map<String, String> headers) async {
    final response = await ApiService().getRequest(
      ApiConstants.emergencyContact,
      headers: headers,
    );
    final body = response.data;
    if (response.statusCode != 200 || body is! Map) {
      throw Exception(_message(body, 'Unable to load emergency contacts'));
    }
    final data = body['data'];
    if (data is! Map) return;
    primary = EmergencyContact.fromJson(data['primary']);
    secondary = EmergencyContact.fromJson(data['secondary']);
  }

  void markEdited() {
    if (!saved) return;
    saved = false;
    notifyListeners();
  }

  void changeRelation(String id, {required bool isPrimary}) {
    (isPrimary ? primary : secondary).relationId = id;
    saved = false;
    notifyListeners();
  }

  Future<String?> save() async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (!isLoaded) return 'Contacts not loaded yet';
    if (isSaving) return 'Already saving';

    isSaving = true;
    saved = false;
    notifyListeners();
    try {
      final response = await ApiService().patchRequest(
        ApiConstants.emergencyContact,
        data: {
          'primary': primary.toJson(),
          'secondary': secondary.toJson(),
        },
        headers: headers,
      );
      debugPrint('EMERGENCY SAVE STATUS: ${response.statusCode}');
      final code = response.statusCode ?? 0;
      final body = response.data;
      if ((code != 200 && code != 201) ||
          (body is Map && body['success'] == false)) {
        return _message(body, 'Unable to save emergency contacts');
      }
      saved = true;
      return null;
    } catch (e) {
      debugPrint('EMERGENCY SAVE ERROR: $e');
      return _clean(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
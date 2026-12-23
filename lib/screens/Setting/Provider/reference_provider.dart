import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/reference_model.dart';

class ReferenceProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  bool isLoaded = false;
  bool saved = false;
  String? errorMessage;

  ReferenceBlock first = ReferenceBlock();
  ReferenceBlock second = ReferenceBlock();

  static const types = [
    ReferenceTypeOption(id: 'friend', name: 'Friend'),
    ReferenceTypeOption(id: 'family', name: 'Family'),
    ReferenceTypeOption(id: 'colleague', name: 'Colleague'),
    ReferenceTypeOption(id: 'former_employer', name: 'Former employer'),
    ReferenceTypeOption(id: 'other', name: 'Other'),
    ReferenceTypeOption(id: 'internal', name: 'Internal'),
  ];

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
    first = ReferenceBlock();
    second = ReferenceBlock();
    notifyListeners();

    try {
      final headers = _headers;
      if (headers == null) throw Exception('Please login again');
      final response = await ApiService().getRequest(
        ApiConstants.referenceDetail,
        headers: headers,
      );
      debugPrint('REFERENCE GET STATUS: ${response.statusCode}');
      debugPrint('REFERENCE GET BODY: ${response.data}');
      final body = response.data;
      if (response.statusCode != 200 || body is! Map) {
        throw Exception(_message(body, 'Unable to load references'));
      }
      final data = body['data'] is Map ? body['data'] as Map : body;
      first = ReferenceBlock.fromJson(data['first']);
      second = ReferenceBlock.fromJson(data['second']);
      isLoaded = true;
    } catch (e) {
      errorMessage = _clean(e);
      debugPrint('REFERENCE LOAD ERROR: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void markEdited() {
    if (!saved) return;
    saved = false;
    notifyListeners();
  }

  void changeType(String type, {required bool isFirst}) {
    (isFirst ? first : second).type = type;
    saved = false;
    notifyListeners();
  }

  Future<String?> save() async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (!isLoaded) return 'References not loaded yet';
    if (isSaving) return 'Already saving';

    isSaving = true;
    saved = false;
    notifyListeners();
    try {
      final response = await ApiService().patchRequest(
        ApiConstants.referenceDetail,
        data: {
          'first': first.toJson(),
          'second': second.toJson(),
        },
        headers: headers,
      );
      debugPrint('REFERENCE SAVE STATUS: ${response.statusCode}');
      debugPrint('REFERENCE SAVE BODY: ${response.data}');
      final code = response.statusCode ?? 0;
      final body = response.data;
      if ((code != 200 && code != 201) ||
          (body is Map && body['success'] == false)) {
        return _message(body, 'Unable to save references');
      }
      saved = true;
      return null;
    } catch (e) {
      debugPrint('REFERENCE SAVE ERROR: $e');
      return _clean(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}

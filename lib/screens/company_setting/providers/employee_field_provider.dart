import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/employee_field_model.dart';

class EmployeeFieldProvider extends ChangeNotifier {
  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  // TEXT, NUMBER confirmed; baaki backend se match karein
  static const types = ['TEXT', 'NUMBER', 'DATE', 'BOOLEAN', 'SELECT'];

  List<CustomFieldModel> items = [];
  bool isLoading = false;
  bool isSaving = false;
  String? error;

  final labelController = TextEditingController();
  final keyController = TextEditingController();
  final optionsController = TextEditingController();
  String type = 'TEXT';
  bool isRequired = false;
  bool visible = true;
  bool editable = false;
  bool isActive = true;
  CustomFieldModel? editing;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = _data(
        await ApiService().getRequest(
          '${ApiConstants.customFields}?entity=EMPLOYEE&all=1',
          headers: _headers,
        ),
      );
      items = (data as List)
          .map(
            (e) =>
                CustomFieldModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (e) {
      error = _message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  void initForm([CustomFieldModel? f]) {
    editing = f;
    labelController.text = f?.label ?? '';
    keyController.text = f?.key ?? '';
    optionsController.text = f?.options.join(', ') ?? '';
    type = f?.type ?? 'TEXT';
    isRequired = f?.required ?? false;
    visible = f?.visibleToEmployee ?? true;
    editable = f?.editableByEmployee ?? false;
    isActive = f?.isActive ?? true;
  }

  void update({
    String? type,
    bool? isRequired,
    bool? visible,
    bool? editable,
    bool? isActive,
  }) {
    this.type = type ?? this.type;
    this.isRequired = isRequired ?? this.isRequired;
    this.visible = visible ?? this.visible;
    this.editable = editable ?? this.editable;
    this.isActive = isActive ?? this.isActive;
    notifyListeners();
  }

  /// Success par null, fail par error message.
  Future<String?> save() {
    final current = editing;
    final body = <String, dynamic>{
      'label': labelController.text.trim(),
      'required': isRequired,
      'visibleToEmployee': visible,
      'editableByEmployee': editable,
    };

    if (current == null) {
      body.addAll({
        'entity': 'EMPLOYEE',
        'key': keyController.text.trim(),
        'type': type,
      });
    } else {
      body['isActive'] = isActive; // key aur type edit nahi hote
    }
    if (type == 'SELECT') {
      body['options'] = optionsController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return _submit(
      () => current == null
          ? ApiService().postRequest(
              ApiConstants.customFields,
              data: body,
              headers: _headers,
            )
          : ApiService().patchRequest(
              '${ApiConstants.customFields}/${current.id}',
              data: body,
              headers: _headers,
            ),
    );
  }

  Future<String?> delete(CustomFieldModel f) => _submit(
    () => ApiService().deleteRequest(
      '${ApiConstants.customFields}/${f.id}',
      headers: _headers,
    ),
  );

  Future<String?> _submit(Future<dynamic> Function() request) async {
    if (isSaving) return 'Please wait';
    isSaving = true;
    notifyListeners();
    try {
      _data(await request());
      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  dynamic _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      throw Exception(_serverMessage(body) ?? 'Something went wrong');
    }
    return body is Map ? body['data'] : null;
  }

  String? _serverMessage(dynamic body) {
    if (body is! Map) return null;
    final error = body['error'];
    return (body['message'] ?? (error is Map ? error['message'] : error))
        ?.toString();
  }

  String _message(Object e) {
    debugPrint('CUSTOM FIELD ERROR = $e');
    if (e is DioException) {
      return _serverMessage(e.response?.data) ?? 'Something went wrong';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    labelController.dispose();
    keyController.dispose();
    optionsController.dispose();
    super.dispose();
  }
}

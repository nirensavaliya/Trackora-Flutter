import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/letter_template_mddel.dart';

class LetterTemplateProvider extends ChangeNotifier {
  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  static const types = [
    'OFFER',
    'APPOINTMENT',
    'CONFIRMATION',
    'INCREMENT',
    'EXPERIENCE',
    'RELIEVING',
    'WARNING',
    'CUSTOM',
  ];

  List<LetterTemplateModel> items = [];
  List<String> placeholders = [];
  bool isLoading = false;
  bool isSaving = false;
  String? error;

  final nameController = TextEditingController();
  final signatoryNameController = TextEditingController();
  final signatoryTitleController = TextEditingController();
  final bodyController = TextEditingController();
  String type = 'APPOINTMENT';
  bool letterhead = true;
  bool requiresAck = false;
  bool isActive = true;
  LetterTemplateModel? editing;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = _data(
        await ApiService().getRequest(
          ApiConstants.letterTemplates,
          headers: _headers,
        ),
      );
      items = (data as List)
          .map(
            (e) => LetterTemplateModel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } catch (e) {
      error = _message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadPlaceholders() async {
    if (placeholders.isNotEmpty) return;
    try {
      final data = _data(
        await ApiService().getRequest(
          ApiConstants.letterPlaceholders,
          headers: _headers,
        ),
      );
      placeholders = (data as List).map((e) => e.toString()).toList();
      notifyListeners();
    } catch (e) {
      debugPrint('PLACEHOLDER ERROR = $e');
    }
  }

  void initForm([LetterTemplateModel? t]) {
    editing = t;
    nameController.text = t?.name ?? '';
    signatoryNameController.text = t?.signatoryName ?? '';
    signatoryTitleController.text = t?.signatoryTitle ?? '';
    bodyController.text = t?.body ?? 'Dear {{employee.name}},\n\n';
    type = t?.type ?? 'APPOINTMENT';
    letterhead = t?.letterhead ?? true;
    requiresAck = t?.requiresAck ?? false;
    isActive = t?.isActive ?? true;
    loadPlaceholders();
  }

  void update({
    String? type,
    bool? letterhead,
    bool? requiresAck,
    bool? isActive,
  }) {
    this.type = type ?? this.type;
    this.letterhead = letterhead ?? this.letterhead;
    this.requiresAck = requiresAck ?? this.requiresAck;
    this.isActive = isActive ?? this.isActive;
    notifyListeners();
  }

  /// Cursor ki jagah par {{placeholder}} daalta hai.
  void insertPlaceholder(String key) {
    // "extra.<any name>" jaisa ho to "{{extra.}}" daal ke cursor andar
    final open = key.indexOf('<');
    final text = '{{${open < 0 ? key : key.substring(0, open)}}}';
    final value = bodyController.value;
    final sel = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    bodyController.value = TextEditingValue(
      text: value.text.replaceRange(sel.start, sel.end, text),
      selection: TextSelection.collapsed(
        offset: sel.start + text.length - (open < 0 ? 0 : 2),
      ),
    );
  }

  /// Success par null, fail par error message.
  Future<String?> save() async {
    if (isSaving) return 'Already saving';
    isSaving = true;
    notifyListeners();
    try {
      final signName = signatoryNameController.text.trim();
      final signTitle = signatoryTitleController.text.trim();
      final isNew = editing == null;
      final body = <String, dynamic>{
        'type': type,
        'name': nameController.text.trim(),
        'body': bodyController.text,
        'letterhead': letterhead,
        'requiresAck': requiresAck,
        'isActive': isActive,
        // naye me khaali field skip, edit me null bhej ke clear
        if (!isNew || signName.isNotEmpty)
          'signatoryName': signName.isEmpty ? null : signName,
        if (!isNew || signTitle.isNotEmpty)
          'signatoryTitle': signTitle.isEmpty ? null : signTitle,
      };
      final response = isNew
          ? await ApiService().postRequest(
              ApiConstants.letterTemplates,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.letterTemplates}/${editing!.id}',
              data: body,
              headers: _headers,
            );
      _data(response);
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
    debugPrint('LETTER TEMPLATE ERROR = $e');
    if (e is DioException) {
      return _serverMessage(e.response?.data) ?? 'Something went wrong';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    nameController.dispose();
    signatoryNameController.dispose();
    signatoryTitleController.dispose();
    bodyController.dispose();
    super.dispose();
  }
}

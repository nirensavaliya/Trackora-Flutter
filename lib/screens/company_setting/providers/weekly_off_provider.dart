import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/weekly_off_model.dart';

class WeeklyOffProvider extends ChangeNotifier {
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';
  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  static const int _pageSize = 20;

  List<WeeklyOffPattern> items = [];
  bool isLoading = false;
  String? error;
  bool _reloadAgain = false;

  // ───────────── New / Edit form ─────────────

  final nameController = TextEditingController();
  final Map<String, OffMode> modes = {};
  final Map<String, Set<int>> weeks = {};
  bool isDefault = false;
  bool isSaving = false;
  String? _editingId;

  /// Dialog kholne se pehle call karein. [pattern] null ho to naya form.
  void initForm([WeeklyOffPattern? pattern]) {
    _editingId = pattern?.id;
    nameController.text = pattern?.name ?? '';
    isDefault = pattern?.isDefault ?? false;
    isSaving = false;

    for (final day in weekDays.keys) {
      // Naye pattern me web ki tarah Sunday "Every week" rehta hai.
      final value = pattern == null
          ? (day == 'SUN' ? 'all' : null)
          : pattern.rules[day];

      weeks[day] = {};
      if (value == 'all') {
        modes[day] = OffMode.everyWeek;
      } else if (value is List && value.isNotEmpty) {
        modes[day] = OffMode.someWeeks;
        weeks[day] = value.map((e) => (e as num).toInt()).toSet();
      } else {
        modes[day] = OffMode.working;
      }
    }
  }

  void setMode(String day, OffMode mode) {
    modes[day] = mode;
    notifyListeners();
  }

  void toggleWeek(String day, int week, bool selected) {
    selected ? weeks[day]!.add(week) : weeks[day]!.remove(week);
    notifyListeners();
  }

  void setDefault(bool value) {
    isDefault = value;
    notifyListeners();
  }

  /// API wala format: {"SUN": "all", "MON": [1, 2, 4]}
  /// Working wale din bheje hi nahi jaate.
  Map<String, dynamic> get formRules {
    final rules = <String, dynamic>{};
    for (final day in weekDays.keys) {
      if (modes[day] == OffMode.everyWeek) {
        rules[day] = 'all';
      } else if (modes[day] == OffMode.someWeeks && weeks[day]!.isNotEmpty) {
        rules[day] = weeks[day]!.toList()..sort();
      }
    }
    return rules;
  }

  String? _validateForm() {
    for (final day in weekDays.entries) {
      if (modes[day.key] == OffMode.someWeeks && weeks[day.key]!.isEmpty) {
        return 'Select at least one week for ${day.value}';
      }
    }
    if (formRules.isEmpty) return 'Select at least one off day';
    return null;
  }

  // ───────────── API ─────────────

  Future<void> load() async {
    if (isLoading) {
      _reloadAgain = true;
      return;
    }
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      do {
        _reloadAgain = false;
        final all = <WeeklyOffPattern>[];
        var page = 1;
        while (true) {
          final data = _data(
            await ApiService().getRequest(
              '${ApiConstants.weeklyOffPatterns}'
              '?page=$page&pageSize=$_pageSize',
              headers: _headers,
            ),
          );
          final list = (data['items'] as List? ?? [])
              .map(
                (e) => WeeklyOffPattern.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();
          all.addAll(list);

          final total = (data['total'] as num?)?.toInt() ?? all.length;
          if (list.isEmpty || all.length >= total) break;
          page++;
        }
        items = all;
      } while (_reloadAgain);
    } catch (e) {
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  /// Success par null, fail par error message.
  Future<String?> save() async {
    final invalid = _validateForm();
    if (invalid != null) return invalid;

    isSaving = true;
    notifyListeners();

    try {
      final body = {
        'name': nameController.text.trim(),
        'rules': formRules,
        'isDefault': isDefault,
      };
      debugPrint('WEEKLY OFF BODY = $body');

      final response = _editingId == null
          ? await ApiService().postRequest(
              ApiConstants.weeklyOffPatterns,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.weeklyOffPatterns}/$_editingId',
              data: body,
              headers: _headers,
            );
      _data(response);

      // Default badalne par doosre patterns bhi badalte hain.
      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> delete(WeeklyOffPattern pattern) async {
    try {
      _data(
        await ApiService().deleteRequest(
          '${ApiConstants.weeklyOffPatterns}/${pattern.id}',
          headers: _headers,
        ),
      );
      items = items.where((e) => e.id != pattern.id).toList();
      notifyListeners();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Map<String, dynamic> _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    final failed = body is Map && body['success'] == false;

    if (code < 200 || code >= 300 || failed) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }

    final data = body is Map ? body['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  String? _serverMessage(dynamic body) {
    if (body is! Map) return null;
    final error = body['error'];
    final message =
        body['message'] ?? (error is Map ? error['message'] : error);
    return message?.toString();
  }

  String _message(Object e) {
    if (e is _ApiException) return e.message;
    debugPrint('WEEKLY OFF ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);

  final String message;
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/shift_model.dart';

enum ShiftFilter {
  all('Active and inactive'),
  active('Active'),
  inactive('Inactive');

  const ShiftFilter(this.label);
  final String label;
}

class ShiftProvider extends ChangeNotifier {
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';
  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  static const int _pageSize = 20;

  List<Shift> _items = [];
  String query = '';
  ShiftFilter filter = ShiftFilter.all;
  bool isLoading = false;
  String? error;
  bool _reloadAgain = false;

  // ───────────── New / Edit shift form ─────────────

  final nameController = TextEditingController();
  final codeController = TextEditingController();
  final breakController = TextEditingController();
  final graceInController = TextEditingController();
  final graceOutController = TextEditingController();
  final halfDayController = TextEditingController();
  final fullDayController = TextEditingController();

  TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay endTime = const TimeOfDay(hour: 18, minute: 0);
  String colour = '#00665e';
  bool isNightShift = false;
  bool isDefault = false;
  bool isActive = true;
  bool isSaving = false;
  String? _editingId;

  /// Dialog kholne se pehle call karein. [shift] null ho to naya form.
  void initForm([Shift? shift]) {
    _editingId = shift?.id;
    nameController.text = shift?.name ?? '';
    codeController.text = shift?.code ?? '';
    breakController.text = '${shift?.breakMinutes ?? 60}';
    graceInController.text = '${shift?.graceInMinutes ?? 10}';
    graceOutController.text = '${shift?.graceOutMinutes ?? 10}';
    halfDayController.text = '${shift?.halfDayMinHours ?? 4}';
    fullDayController.text = '${shift?.fullDayMinHours ?? 8}';
    startTime = _parse(shift?.startTime ?? '09:00');
    endTime = _parse(shift?.endTime ?? '18:00');
    colour = shift?.colour ?? '#00665e';
    isNightShift = shift?.isNightShift ?? false;
    isDefault = shift?.isDefault ?? false;
    isActive = shift?.isActive ?? true;
    isSaving = false;
  }

  void setStartTime(TimeOfDay value) {
    startTime = value;
    notifyListeners();
  }

  void setEndTime(TimeOfDay value) {
    endTime = value;
    notifyListeners();
  }

  void setColour(String value) {
    colour = value;
    notifyListeners();
  }

  void setNightShift(bool value) {
    isNightShift = value;
    notifyListeners();
  }

  void setDefault(bool value) {
    isDefault = value;
    notifyListeners();
  }

  void setActive(bool value) {
    isActive = value;
    notifyListeners();
  }

  TimeOfDay _parse(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  String _apiTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  /// 4.0 ko 4 bhejta hai, 4.5 ko 4.5.
  num _number(String text) {
    final value = double.parse(text.trim());
    return value == value.roundToDouble() ? value.toInt() : value;
  }

  Map<String, dynamic> _body() => {
    'name': nameController.text.trim(),
    'code': codeController.text.trim(),
    'startTime': _apiTime(startTime),
    'endTime': _apiTime(endTime),
    'isNightShift': isNightShift,
    'breakMinutes': int.parse(breakController.text.trim()),
    'graceInMinutes': int.parse(graceInController.text.trim()),
    'graceOutMinutes': int.parse(graceOutController.text.trim()),
    'halfDayMinHours': _number(halfDayController.text),
    'fullDayMinHours': _number(fullDayController.text),
    'colour': colour,
    'isDefault': isDefault,
    'isActive': isActive,
  };

  @override
  void dispose() {
    for (final c in [
      nameController,
      codeController,
      breakController,
      graceInController,
      graceOutController,
      halfDayController,
      fullDayController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ───────────── List ─────────────

  List<Shift> get items {
    final q = query.trim().toLowerCase();
    return _items.where((s) {
      final matchesFilter = switch (filter) {
        ShiftFilter.all => true,
        ShiftFilter.active => s.isActive,
        ShiftFilter.inactive => !s.isActive,
      };
      final matchesQuery =
          q.isEmpty ||
          s.name.toLowerCase().contains(q) ||
          s.code.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void setFilter(ShiftFilter value) {
    filter = value;
    notifyListeners();
  }

  /// Saare pages load karta hai, taaki search/filter poori list par chale.
  Future<void> load() async {
    if (isLoading) {
      // Chal rahe load ke baad ek baar aur load hoga.
      _reloadAgain = true;
      return;
    }
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      do {
        _reloadAgain = false;
        final all = <Shift>[];
        var page = 1;
        while (true) {
          final data = _data(
            await ApiService().getRequest(
              '${ApiConstants.shifts}?page=$page&pageSize=$_pageSize',
              headers: _headers,
            ),
          );
          final list = (data['items'] as List? ?? [])
              .map((e) => Shift.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
          all.addAll(list);

          final total = (data['total'] as num?)?.toInt() ?? all.length;
          if (list.isEmpty || all.length >= total) break;
          page++;
        }
        _items = all;
      } while (_reloadAgain);
    } catch (e) {
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  /// Form ka data POST (naya) ya PATCH (edit) karta hai.
  /// Success par null, fail par error message.
  Future<String?> saveShift() async {
    final start = startTime.hour * 60 + startTime.minute;
    final end = endTime.hour * 60 + endTime.minute;
    if (!isNightShift && end <= start) {
      return 'End time must be after start time, or tick Night shift';
    }

    isSaving = true;
    notifyListeners();

    try {
      final body = _body();
      debugPrint('SHIFT BODY = $body');

      final response = _editingId == null
          ? await ApiService().postRequest(
              ApiConstants.shifts,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.shifts}/$_editingId',
              data: body,
              headers: _headers,
            );
      debugPrint('SHIFT RESPONSE = ${response.data}');
      _data(response);

      // Server se taaza list, taaki Default / Active status sahi dikhe.
      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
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
    debugPrint('SHIFT ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);

  final String message;
}

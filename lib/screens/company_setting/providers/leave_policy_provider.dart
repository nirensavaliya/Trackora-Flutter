import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/leave_type_setting_model.dart';

enum LeaveStatusFilter {
  all('Active and inactive'),
  active('Active'),
  inactive('Inactive');

  const LeaveStatusFilter(this.label);
  final String label;
}

class LeavePolicyProvider extends ChangeNotifier {
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';
  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  static const int _pageSize = 20;

  static const accrualTypes = [
    'YEARLY_UPFRONT',
    'MONTHLY',
    'QUARTERLY',
    'NONE',
  ];
  static const genders = ['MALE', 'FEMALE', 'ANY', 'OTHER'];
  static const employmentTypes = [
    'PERMANENT',
    'PROBATION',
    'CONTRACT',
    'INTERN',
    'CONSULTANT',
  ];

  static const requiredNumbers = {
    'accrualAmount': '12',
    'annualQuota': '12',
    'waitingDaysAfterJoin': '0',
  };

  static const optionalNumbers = [
    'noticeDays',
    'minPerRequest',
    'maxPerRequest',
    'documentRequiredAfterDays',
    'maxNegative',
    'maxCarryForward',
    'maxEncashable',
    'compOffExpiryDays',
  ];

  static const flagDefaults = {
    'isPaid': true,
    'isActive': true,
    'prorateForJoiners': true,
    'probationAllowed': true,
    'allowHalfDay': true,
    'allowNegativeBalance': false,
    'carryForward': false,
    'encashable': false,
    'lapseAtYearEnd': true,
    'isCompOff': false,
    'countWeeklyOffsInBetween': false,
    'countHolidaysInBetween': false,
  };

  // ───────────── List ─────────────

  List<LeaveTypeSetting> _items = [];
  String query = '';
  LeaveStatusFilter filter = LeaveStatusFilter.all;
  bool isLoading = false;
  String? error;
  bool _reloadAgain = false;

  List<LeaveTypeSetting> get items {
    final q = query.trim().toLowerCase();
    return _items.where((t) {
      final statusOk = switch (filter) {
        LeaveStatusFilter.all => true,
        LeaveStatusFilter.active => t.isActive,
        LeaveStatusFilter.inactive => !t.isActive,
      };
      return statusOk &&
          (q.isEmpty ||
              t.name.toLowerCase().contains(q) ||
              t.code.toLowerCase().contains(q));
    }).toList();
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void setFilter(LeaveStatusFilter value) {
    filter = value;
    notifyListeners();
  }

  // ───────────── New / Edit form ─────────────

  final nameController = TextEditingController();
  final codeController = TextEditingController();
  final Map<String, TextEditingController> numbers = {
    for (final key in [...requiredNumbers.keys, ...optionalNumbers])
      key: TextEditingController(),
  };
  final Map<String, bool> flags = {};
  final Set<String> selectedEmploymentTypes = {};
  String accrualType = 'YEARLY_UPFRONT';
  String? applicableGender; // null = Any
  bool isSaving = false;
  String? _editingId;

  /// Dialog kholne se pehle call karein. [type] null ho to naya form.
  void initForm([LeaveTypeSetting? type]) {
    final raw = type?.raw;
    _editingId = type?.id;
    nameController.text = type?.name ?? '';
    codeController.text = type?.code ?? '';

    numbers.forEach((key, controller) {
      final value = raw == null ? requiredNumbers[key] : raw[key];
      controller.text = value?.toString() ?? '';
    });

    flagDefaults.forEach((key, fallback) {
      flags[key] = raw?[key] as bool? ?? fallback;
    });

    selectedEmploymentTypes
      ..clear()
      ..addAll(
        (raw?['applicableEmploymentTypes'] as List? ?? []).map(
          (e) => e.toString(),
        ),
      );
    accrualType = raw?['accrualType']?.toString() ?? 'YEARLY_UPFRONT';
    applicableGender = raw?['applicableGender']?.toString();
    isSaving = false;
  }

  void setAccrualType(String value) {
    accrualType = value;
    notifyListeners();
  }

  void setGender(String? value) {
    applicableGender = value;
    notifyListeners();
  }

  void setFlag(String key, bool value) {
    flags[key] = value;
    notifyListeners();
  }

  void toggleEmploymentType(String type, bool selected) {
    selected
        ? selectedEmploymentTypes.add(type)
        : selectedEmploymentTypes.remove(type);
    notifyListeners();
  }

  /// 12.0 ko 12 bhejta hai, 1.5 ko 1.5. Khaali ho to null.
  num? _number(String key) {
    final value = double.tryParse(numbers[key]!.text.trim());
    if (value == null) return null;
    return value == value.roundToDouble() ? value.toInt() : value;
  }

  Map<String, dynamic> _body() => {
    'name': nameController.text.trim(),
    'code': codeController.text.trim(),
    'accrualType': accrualType,
    for (final key in numbers.keys) key: _number(key),
    ...flags,
    'applicableGender': applicableGender,
    'applicableEmploymentTypes': selectedEmploymentTypes.toList(),
  };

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
        final all = <LeaveTypeSetting>[];
        var page = 1;
        while (true) {
          final data = _data(
            await ApiService().getRequest(
              '${ApiConstants.leaveTypes}?page=$page&pageSize=$_pageSize',
              headers: _headers,
            ),
          );
          final list = (data['items'] as List? ?? [])
              .map(
                (e) => LeaveTypeSetting.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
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

  /// Success par null, fail par error message.
  Future<String?> save() async {
    final min = _number('minPerRequest');
    final max = _number('maxPerRequest');
    if (min != null && max != null && min > max) {
      return 'Min days cannot be more than max days';
    }

    isSaving = true;
    notifyListeners();

    try {
      final body = _body();
      debugPrint('LEAVE TYPE BODY = $body');

      final response = _editingId == null
          ? await ApiService().postRequest(
              ApiConstants.leaveTypes,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.leaveTypes}/$_editingId',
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
    debugPrint('LEAVE TYPE ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    nameController.dispose();
    codeController.dispose();
    for (final c in numbers.values) {
      c.dispose();
    }
    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);

  final String message;
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/shift_model.dart';

enum ShiftFilter {
  all('All', null),
  fixed('Fixed', 'FIXED'),
  flexi('Flexi', 'FLEXI'),
  auto('Auto', 'AUTO');

  const ShiftFilter(this.label, this.type);
  final String label;
  final String? type;
}

// Swagger does not list these values. Check them against the web app's request.
const kFirstLast = 'FIRST_LAST';
const kEveryValid = 'EVERY_VALID';

const kWeekDays = {
  'MON': 'Monday',
  'TUE': 'Tuesday',
  'WED': 'Wednesday',
  'THU': 'Thursday',
  'FRI': 'Friday',
  'SAT': 'Saturday',
  'SUN': 'Sunday',
};
/// Rule field key (sent to the API) -> label shown on screen.
const kRuleFields = {
  'branch': 'Branch',
  'department': 'Department',
  'designation': 'Designation',
  'grade': 'Grade',
  'employmentType': 'Employment type',
};

String ruleFieldLabel(String field) => kRuleFields[field] ?? field;

class AutoSlot extends TimingRow {
  String name;
  TimeOfDay? clockInFrom, clockInTo;

  AutoSlot({
    this.name = '',
    this.clockInFrom,
    this.clockInTo,
    super.start,
    super.end,
    super.breakFrom,
    super.breakTo,
  });
}

class TimingRow {
  TimeOfDay? start, end, breakFrom, breakTo;

  TimingRow({this.start, this.end, this.breakFrom, this.breakTo});

  TimingRow copy() =>
      TimingRow(start: start, end: end, breakFrom: breakFrom, breakTo: breakTo);

  static int _span(TimeOfDay? a, TimeOfDay? b) {
    if (a == null || b == null) return 0;
    return (b.hour * 60 + b.minute - a.hour * 60 - a.minute + 1440) % 1440;
  }

  int get gross => _span(start, end);
  int get breakGross => _span(breakFrom, breakTo);

  int effective(bool paid) => (gross - (paid ? 0 : breakGross)).clamp(0, 1440);

  bool get overnight =>
      gross > 0 &&
      end!.hour * 60 + end!.minute < start!.hour * 60 + start!.minute;
}

class ShiftProvider extends ChangeNotifier {
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';

  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  // ───────────── Shift list ─────────────

  List<Shift> _items = [];
  String query = '';
  ShiftFilter filter = ShiftFilter.all;
  List<Shift> get allShifts => _items;

  bool isLoading = false;
  String? error;
  bool _reloadAgain = false;

  List<Shift> get items {
    final q = query.trim().toLowerCase();

    return _items.where((s) {
      final matchesFilter = filter.type == null || s.shiftType == filter.type;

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

  // ───────────── Shift detail data ─────────────

  List<dynamic> employees = [];
  Map<String, dynamic>? assignmentRule;
  List<dynamic> versions = [];

  Map<String, Map<String, String>> shiftOptions = {};
  String? companyName;

  bool isDetailLoading = false;
  String? detailError;

  String? _loadedDetailId;
  int _detailRequestId = 0;

  Future<dynamic> _getDetailData(String path) async {
    final response = await ApiService().getRequest(path, headers: _headers);

    return _data(response);
  }

  List<dynamic> _asList(dynamic data) {
    if (data is List) return data;

    if (data is Map && data['items'] is List) {
      return data['items'] as List;
    }

    return [];
  }

  Future<Map<String, String>> _loadOption(String path) async {
    try {
      final options = <String, String>{};

      for (final item in _asList(await _getDetailData(path))) {
        if (item is String) {
          options[item] = item;
        } else if (item is Map) {
          final id = item['id'] ?? item['code'] ?? item['value'];
          if (id == null) continue;
          options['$id'] = '${item['name'] ?? item['label'] ?? id}';
        }
      }

      return options;
    } catch (e) {
      debugPrint('SHIFT OPTION ERROR $path = $e');
      return {};
    }
  }

  /// Loads employees, assignment rule, versions, options and company.
  Future<void> loadShiftDetails(String shiftId, {bool force = false}) async {
    if (!force && _loadedDetailId == shiftId && !isDetailLoading) {
      return;
    }

    if (isDetailLoading && _loadedDetailId == shiftId && !force) {
      return;
    }

    final requestId = ++_detailRequestId;

    _loadedDetailId = shiftId;
    isDetailLoading = true;
    detailError = null;

    employees = [];
    assignmentRule = null;
    versions = [];
    shiftOptions = {};
    companyName = null;

    notifyListeners();

    try {
      final base = '${ApiConstants.shifts}/$shiftId';

      // Load the three main detail APIs.
      final results = await Future.wait([
        _getDetailData('$base/employees'),
        _getDetailData('$base/rule'),
        _getDetailData('$base/versions'),
      ]);

      if (requestId != _detailRequestId) return;

      employees = _asList(results[0]);

      assignmentRule = results[1] is Map
          ? Map<String, dynamic>.from(results[1] as Map)
          : null;

      versions = _asList(results[2]);

      final optionResults = await Future.wait([
        _loadOption(ApiConstants.branches),
        _loadOption(ApiConstants.departments),
        _loadOption(ApiConstants.designations),
        _loadOption(ApiConstants.grades),
        _loadOption(ApiConstants.employmentTypes),
      ]);

      if (requestId != _detailRequestId) return;

      shiftOptions = {
        'branch': optionResults[0],
        'department': optionResults[1],
        'designation': optionResults[2],
        'grade': optionResults[3],
        'employmentType': optionResults[4],
      };

      // Company name is optional.
      try {
        final companyData = await _getDetailData(ApiConstants.tenants);

        if (requestId != _detailRequestId) return;

        if (companyData is Map) {
          companyName = companyData['name']?.toString();
        }
      } catch (e) {
        debugPrint('SHIFT COMPANY ERROR = $e');
      }
    } catch (e) {
      if (requestId == _detailRequestId) {
        detailError = _message(e);
        debugPrint('SHIFT DETAIL ERROR = $e');
      }
    } finally {
      if (requestId == _detailRequestId) {
        isDetailLoading = false;
        notifyListeners();
      }
    }
  }

  /// Force reload after editing or when the user retries.
  Future<void> refreshShiftDetails(String shiftId) {
    return loadShiftDetails(shiftId, force: true);
  }

  // ───────────── New / Edit shift form ─────────────

  final nameController = TextEditingController();
  final codeController = TextEditingController();
  final descriptionController = TextEditingController();
  final graceInController = TextEditingController();
  final graceOutController = TextEditingController();
  final halfDayController = TextEditingController();
  final fullDayController = TextEditingController();
  final outPunchController = TextEditingController();

  TimingRow allDays = TimingRow();
  Map<String, TimingRow> days = {};
  List<AutoSlot> slots = [];

  bool perDay = false;
  bool breakFlexible = false;
  bool breakPaid = false;
  bool dailyGraceBank = false;
  bool isDefault = false;
  bool isActive = true;
  bool isSaving = false;

  String totalHoursMethod = kEveryValid;
  String colour = '#00665e';
  String shiftType = 'FIXED';

  int _oldBreakMinutes = 0;
  String? _editingId;

  /// Call before opening the dialog. A null shift means a new form.
  void initForm([Shift? shift, String type = 'FIXED']) {
    _editingId = shift?.id;

    nameController.text = shift?.name ?? '';
    codeController.text = shift?.code ?? '';
    descriptionController.text = shift?.description ?? '';

    graceInController.text = '${shift?.graceInMinutes ?? 10}';
    graceOutController.text = '${shift?.graceOutMinutes ?? 10}';
    halfDayController.text = '${shift?.halfDayMinHours ?? 4}';
    fullDayController.text = '${shift?.fullDayMinHours ?? 8}';
    outPunchController.text = '${shift?.outPunchWindowHours ?? 16}';

    allDays = TimingRow(
      start: _parse(shift?.startTime),
      end: _parse(shift?.endTime),
      breakFrom: _parse(shift?.breakFrom),
      breakTo: _parse(shift?.breakTo),
    );

    perDay = shift?.dayTimings.isNotEmpty ?? false;

    days = {
      for (final key in kWeekDays.keys)
        key: switch (shift?.dayTimings[key]) {
          final d? => TimingRow(
            start: _parse(d.startTime),
            end: _parse(d.endTime),
            breakFrom: _parse(d.breakFrom),
            breakTo: _parse(d.breakTo),
          ),
          null => allDays.copy(),
        },
    };

    breakFlexible = shift?.breakFlexible ?? false;
    breakPaid = shift?.breakPaid ?? false;
    dailyGraceBank = shift?.dailyGraceBank ?? false;
    isDefault = shift?.isDefault ?? false;
    isActive = shift?.isActive ?? true;

    totalHoursMethod = shift?.totalHoursMethod ?? kEveryValid;
    colour = shift?.colour ?? '#00665e';
    shiftType = shift?.shiftType ?? type;

    slots = [
      for (final s in shift?.slots ?? const <Map>[])
        AutoSlot(
          name: s['name']?.toString() ?? '',
          clockInFrom: _parse(s['clockInFrom']?.toString()),
          clockInTo: _parse(s['clockInTo']?.toString()),
          start: _parse(s['startTime']?.toString()),
          end: _parse(s['endTime']?.toString()),
          breakFrom: _parse(s['breakFrom']?.toString()),
          breakTo: _parse(s['breakTo']?.toString()),
        ),
    ];

    if (shiftType == 'AUTO') perDay = false;

    _oldBreakMinutes = shift?.breakMinutes ?? 0;
    isSaving = false;
  }

  /// Change any form value and rebuild the dialog.
  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void setPerDay(bool value) => update(() {
    perDay = value;

    if (value) {
      days = {for (final key in kWeekDays.keys) key: allDays.copy()};
    }
  });

  TimeOfDay? _parse(String? value) {
    final parts = (value ?? '').split(':');
    if (parts.length < 2) return null;

    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);

    return h == null || m == null ? null : TimeOfDay(hour: h, minute: m);
  }

  String _apiTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  /// Sends 4.0 as 4, and 4.5 as 4.5.
  num _number(String text) {
    final value = double.parse(text.trim());

    return value == value.roundToDouble() ? value.toInt() : value;
  }

  Map<String, dynamic> _timing(TimingRow r) => {
    'startTime': _apiTime(r.start!),
    'endTime': _apiTime(r.end!),
    if (r.breakFrom != null) 'breakFrom': _apiTime(r.breakFrom!),
    if (r.breakTo != null) 'breakTo': _apiTime(r.breakTo!),
  };

  Map<String, dynamic> _body() {
    final isAuto = shiftType == 'AUTO';
    final isFlexi = shiftType == 'FLEXI';

    // The first slot / first day fills the top-level timing fields.
    final TimingRow main = isAuto
        ? slots.first
        : perDay
        ? days.values.first
        : allDays;

    final Iterable<TimingRow> rows = isAuto
        ? slots
        : perDay
        ? days.values
        : [allDays];

    return {
      'name': nameController.text.trim(),
      'code': codeController.text.trim(),
      'description': descriptionController.text.trim(),
      'shiftType': shiftType,
      ..._timing(main),
      'isNightShift': rows.any((r) => r.overnight),
      'breakMinutes': main.breakFrom == null
          ? _oldBreakMinutes
          : main.breakGross,
      'breakPaid': isFlexi ? false : breakPaid,
      'breakFlexible': isAuto ? false : breakFlexible,
      'graceInMinutes': isFlexi ? 0 : int.parse(graceInController.text.trim()),
      'graceOutMinutes': isFlexi
          ? 0
          : int.parse(graceOutController.text.trim()),
      'halfDayMinHours': _number(halfDayController.text),
      'fullDayMinHours': _number(fullDayController.text),
      'outPunchWindowHours': _number(outPunchController.text),
      'dailyGraceBank': isFlexi ? false : dailyGraceBank,
      'totalHoursMethod': totalHoursMethod,
      'dayTimings': perDay
          ? {for (final e in days.entries) e.key: _timing(e.value)}
          : <String, dynamic>{},
      if (isAuto)
        'slots': [
          for (final s in slots)
            {
              'name': s.name.trim(),
              'clockInFrom': _apiTime(s.clockInFrom!),
              'clockInTo': _apiTime(s.clockInTo!),
              ..._timing(s),
            },
        ],
      'colour': colour,
      'isDefault': isDefault,
      'isActive': isActive,
    };
  }

  String? _timingError() {
    for (final e in (perDay ? days : {'': allDays}).entries) {
      final r = e.value;
      final day = perDay ? '${kWeekDays[e.key]}: ' : '';
      if (shiftType == 'AUTO') return _slotError();
      if (r.start == null || r.end == null) {
        return '${day}Select shift from and to time';
      }

      if (r.gross == 0) {
        return '${day}Shift from and to time cannot be same';
      }

      if ((r.breakFrom == null) != (r.breakTo == null)) {
        return '${day}Select both break times, or leave both empty';
      }

      if (r.breakGross >= r.gross) {
        return '${day}Break must be shorter than the shift';
      }
    }

    return null;
  }

  String? _slotError() {
    if (slots.isEmpty) return 'Add at least one slot';

    for (var i = 0; i < slots.length; i++) {
      final s = slots[i];
      final label = 'Slot ${i + 1}: ';

      if (s.name.trim().isEmpty) return '${label}Enter the shift name';
      if (s.clockInFrom == null || s.clockInTo == null) {
        return '${label}Select clock in from and to';
      }
      if (s.start == null || s.end == null) {
        return '${label}Select shift from and to';
      }
      if (s.gross == 0) return '${label}Shift from and to cannot be same';
      if ((s.breakFrom == null) != (s.breakTo == null)) {
        return '${label}Select both break times, or leave both empty';
      }
      if (s.breakGross >= s.gross) {
        return '${label}Break must be shorter than the shift';
      }
    }

    return null;
  }

  // ───────────── List API ─────────────

  /// GET /shifts without a page returns all shifts in data.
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

        final data = _data(
          await ApiService().getRequest(ApiConstants.shifts, headers: _headers),
        );

        final list = data is List
            ? data
            : data is Map
            ? data['items']
            : null;

        if (list is! List) {
          throw _ApiException('Unexpected response from server');
        }

        _items = list
            .map((e) => Shift.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } while (_reloadAgain);
    } catch (e) {
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  /// POST (new) or PATCH (edit). Returns null on success, else the error.
  Future<String?> saveShift() async {
    final invalid = _timingError();
    if (invalid != null) return invalid;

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

      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  /// PUT /shifts/{id}/rule. Returns null on success, else the error.
  Future<String?> saveShiftRule(
      String shiftId, {
        required bool enabled,
        required List<Map<String, dynamic>> include,
        required List<Map<String, dynamic>> exclude,
        required bool apply,
      }) async {
    try {
      final body = {
        'enabled': enabled,
        'include': include,
        'exclude': exclude,
        'apply': apply,
      };

      final data = _data(
        await ApiService().putRequest(
          ApiConstants.shiftRule(shiftId),
          data: body,
          headers: _headers,
        ),
      );

      if (_loadedDetailId == shiftId) {
        assignmentRule = data is Map ? Map<String, dynamic>.from(data) : body;
        notifyListeners();
      }
    } catch (e) {
      return _message(e);
    }

    // The rule is saved by now, so a failed reload is not a save error.
    if (apply) {
      try {
        final list = _asList(
          await _getDetailData(ApiConstants.shiftEmployees(shiftId)),
        );
        if (_loadedDetailId == shiftId) employees = list;
        await load(); // updates the employee count on the shift cards
      } catch (e) {
        debugPrint('SHIFT RULE RELOAD ERROR = $e');
      }
    }

    return null;
  }

  // ───────────── Response helpers ─────────────

  /// Checks the response and returns data (List or Map).
  dynamic _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    final failed = body is Map && body['success'] == false;

    if (code < 200 || code >= 300 || failed) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }

    return body is Map ? body['data'] : null;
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

  @override
  void dispose() {
    for (final c in [
      nameController,
      codeController,
      descriptionController,
      graceInController,
      graceOutController,
      halfDayController,
      fullDayController,
      outPunchController,
    ]) {
      c.dispose();
    }

    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);

  final String message;
}

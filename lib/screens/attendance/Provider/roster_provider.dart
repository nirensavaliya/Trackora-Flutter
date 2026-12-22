import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/roster_model.dart';

class RosterProvider extends ChangeNotifier {
  static const int _pageSize = 25;
  static const int _maxPages = 100;

  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;
  int lastSaved = 0;

  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime selectedDate =
  DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  String search = '';
  String? branchId;
  String? departmentId;

  List<ShiftModel> shifts = [];
  List<RosterEmployee> _all = [];
  int _request = 0;

  Map<String, String> get _headers => {
    'Authorization':
    'Bearer ${GetStorageData.readString(GetStorageData.token)}',
  };

  String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  String get selectedKey => dateKey(selectedDate);

  List<RosterEmployee> get items {
    final q = search.trim().toLowerCase();
    return _all.where((e) {
      if (branchId != null && e.branchId != branchId) return false;
      if (departmentId != null && e.departmentId != departmentId) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.employeeCode.toLowerCase().contains(q);
    }).toList();
  }

  Map<String, String> get branches => {
    for (final e in _all)
      if (e.branchId != null) e.branchId!: e.branchName ?? '-',
  };

  Map<String, String> get departments => {
    for (final e in _all)
      if (e.departmentId != null) e.departmentId!: e.departmentName ?? '-',
  };

  ShiftModel? shiftById(String? id) {
    for (final s in shifts) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Selected date par is shift me kitne log (WO / holiday chhod kar)
  int shiftCount(String shiftId) => items.where((e) {
    final c = e.cells[selectedKey];
    return c != null &&
        c.shiftId == shiftId &&
        !c.isWeeklyOff &&
        c.holiday == null;
  }).length;

  int get weeklyOffCount => items.where((e) {
    final c = e.cells[selectedKey];
    return c != null && c.isWeeklyOff && c.holiday == null;
  }).length;

  int get holidayCount =>
      items.where((e) => e.cells[selectedKey]?.holiday != null).length;

  Future<void> load() async {
    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final from = dateKey(month);
      final to = dateKey(DateTime(month.year, month.month + 1, 0));

      final shiftResponse = await ApiService().getRequest(
        '${ApiConstants.shifts}?active=true',
        headers: _headers,
      );
      if (shiftResponse.statusCode != 200) {
        throw Exception('Unable to load shifts');
      }
      final shiftList = (shiftResponse.data['data'] as List? ?? [])
          .map((e) => ShiftModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final result = <RosterEmployee>[];
      final seen = <String>{};
      var page = 1;
      while (page <= _maxPages) {
        final response = await ApiService().getRequest(
          ApiConstants.roster,
          queryParams: {
            'from': from,
            'to': to,
            'page': page,
            'pageSize': _pageSize,
          },
          headers: _headers,
        );
        if (response.statusCode != 200 || response.data['success'] != true) {
          throw Exception('Unable to load roster');
        }

        final data = Map<String, dynamic>.from(response.data['data']);
        final list = data['items'] as List? ?? [];
        var added = 0;
        for (final raw in list) {
          final employee =
              RosterEmployee.fromJson(Map<String, dynamic>.from(raw));
          if (employee.id.isEmpty || !seen.add(employee.id)) continue;
          result.add(employee);
          added++;
        }

        final total = (data['total'] as num?)?.toInt();
        final totalPages = (data['totalPages'] as num?)?.toInt();
        debugPrint(
          'ROSTER PAGE $page: got ${list.length}, loaded ${result.length}'
          '${total == null ? '' : ', total $total'}',
        );

        if (list.isEmpty || added == 0) break;
        if (total != null && result.length >= total) break;
        if (totalPages != null && page >= totalPages) break;
        if (list.length < _pageSize) break;
        page++;
      }

      if (request != _request) return;

      shifts = shiftList;
      _all = result;
      if (!branches.containsKey(branchId)) branchId = null;
      if (!departments.containsKey(departmentId)) departmentId = null;
    } catch (e) {
      if (request != _request) return;
      _all = [];
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('ROSTER ERROR = $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> changeMonth(int step) async {
    month = DateTime(month.year, month.month + step);
    final now = DateTime.now();
    selectedDate = (month.year == now.year && month.month == now.month)
        ? DateTime(now.year, now.month, now.day)
        : month;
    _all = [];
    await load();
  }

  void selectDate(DateTime date) {
    selectedDate = date;
    notifyListeners();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void setFilters({String? branch, String? department}) {
    branchId = branch;
    departmentId = department;
    notifyListeners();
  }

  String _apiMessage(dynamic data, String fallback) {
    if (data is Map && data['message'] != null) {
      final message = data['message'].toString().trim();
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }

  /// PUT /roster. Weekly off uses the confirmed entry shape.
  Future<bool> saveEntries(List<Map<String, dynamic>> entries) async {
    if (entries.isEmpty || isSaving) return false;

    isSaving = true;
    errorMessage = null;
    notifyListeners();

    final payload = {'entries': entries};
    debugPrint('ROSTER SAVE BODY: $payload');

    try {
      final response = await ApiService().putRequest(
        ApiConstants.roster,
        data: payload,
        headers: _headers,
      );
      debugPrint('ROSTER SAVE RESPONSE: ${response.data}');

      final body = response.data;
      if (response.statusCode != 200 ||
          body is! Map ||
          body['success'] != true) {
        errorMessage = _apiMessage(body, 'Unable to save roster');
        isSaving = false;
        notifyListeners();
        return false;
      }

      final data = body['data'];
      lastSaved = data is Map ? (data['saved'] as num?)?.toInt() ?? entries.length : entries.length;
      isSaving = false;
      notifyListeners();
      await load();
      return true;
    } on DioException catch (e) {
      debugPrint('ROSTER SAVE ERROR: ${e.response?.data ?? e.message}');
      errorMessage = _apiMessage(e.response?.data, 'Unable to save roster');
      isSaving = false;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('ROSTER SAVE ERROR: $e');
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      isSaving = false;
      notifyListeners();
      return false;
    }
  }
}
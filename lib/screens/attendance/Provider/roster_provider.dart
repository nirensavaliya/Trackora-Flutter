// lib/screens/attendance/Provider/roster_provider.dart

import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/roster_model.dart';

class RosterProvider extends ChangeNotifier {
  static const int _pageSize = 25;

  bool isLoading = false;
  String? errorMessage;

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
      var page = 1;
      while (true) {
        final response = await ApiService().getRequest(
          '${ApiConstants.roster}?from=$from&to=$to'
              '&page=$page&pageSize=$_pageSize',
          headers: _headers,
        );
        if (response.statusCode != 200 || response.data['success'] != true) {
          throw Exception('Unable to load roster');
        }

        final data = Map<String, dynamic>.from(response.data['data']);
        final list = data['items'] as List? ?? [];
        result.addAll(list.map(
              (e) => RosterEmployee.fromJson(Map<String, dynamic>.from(e)),
        ));

        final total = (data['total'] as num?)?.toInt() ?? 0;
        if (list.isEmpty || result.length >= total) break;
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
}
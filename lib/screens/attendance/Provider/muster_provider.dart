// lib/screens/attendance/Provider/muster_provider.dart

import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/attendance_model.dart';
import 'package:trackora/data/models/muster_model.dart';

class MusterProvider extends ChangeNotifier {
  static const int _pageSize = 25;

  bool isLoading = false;
  String? errorMessage;
  bool locked = false;

  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime selectedDate =
  DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  String search = '';
  String? branchId;
  String? departmentId;

  List<MusterEmployee> _all = [];

  /// Selected date ka IN/OUT, key = employeeCode
  Map<String, AttendanceModel> punches = {};

  int _musterRequest = 0;
  int _punchRequest = 0;

  Map<String, String> get _headers => {
    'Authorization':
    'Bearer ${GetStorageData.readString(GetStorageData.token)}',
  };

  String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  String get selectedKey => dateKey(selectedDate);

  /// Search + branch + department filter
  List<MusterEmployee> get items {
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

  int countCode(String code) =>
      items.where((e) => (e.days[selectedKey]?.code ?? '') == code).length;

  int get lateCount =>
      items.where((e) => e.days[selectedKey]?.isLateMark == true).length;

  Future<void> load() async {
    final request = ++_musterRequest;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = <MusterEmployee>[];
      var isLocked = false;
      var page = 1;

      while (true) {
        final response = await ApiService().getRequest(
          '${ApiConstants.attendanceMuster}?year=${month.year}'
              '&month=${month.month}&page=$page&pageSize=$_pageSize',
          headers: _headers,
        );

        if (response.statusCode != 200 || response.data['success'] != true) {
          throw Exception('Unable to load attendance');
        }

        final data = Map<String, dynamic>.from(response.data['data']);
        final list = data['items'] as List? ?? [];
        result.addAll(list.map(
              (e) => MusterEmployee.fromJson(Map<String, dynamic>.from(e)),
        ));
        isLocked = data['locked'] == true;

        final total = (data['total'] as num?)?.toInt() ?? 0;
        if (list.isEmpty || result.length >= total) break;
        page++;
      }

      if (request != _musterRequest) return;

      _all = result;
      locked = isLocked;
      if (!branches.containsKey(branchId)) branchId = null;
      if (!departments.containsKey(departmentId)) departmentId = null;
    } catch (e) {
      if (request != _musterRequest) return;
      _all = [];
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('MUSTER ERROR = $e');
    }

    isLoading = false;
    notifyListeners();
  }

  /// Muster API me IN/OUT nahi hai, isliye purani attendance API se
  Future<void> loadPunches() async {
    final request = ++_punchRequest;
    final key = selectedKey;
    punches = {};
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        '${ApiConstants.attendance}?from=$key&to=$key',
        headers: _headers,
      );
      if (request != _punchRequest || response.statusCode != 200) return;

      final map = <String, AttendanceModel>{};
      for (final raw in (response.data['data'] as List? ?? [])) {
        final item = AttendanceModel.fromJson(Map<String, dynamic>.from(raw));
        final code = item.employee?.employeeCode;
        final date = item.date ?? item.checkInAt;
        if (code == null || date == null) continue;
        if (dateKey(date.toLocal()) != key) continue;
        map[code] = item;
      }
      punches = map;
      notifyListeners();
    } catch (e) {
      debugPrint('PUNCH ERROR = $e');
    }
  }

  Future<void> refresh() => Future.wait([load(), loadPunches()]);

  Future<void> changeMonth(int step) async {
    month = DateTime(month.year, month.month + step);
    final now = DateTime.now();
    selectedDate = (month.year == now.year && month.month == now.month)
        ? DateTime(now.year, now.month, now.day)
        : month;
    _all = [];
    await refresh();
  }

  Future<void> selectDate(DateTime date) async {
    selectedDate = date;
    await loadPunches();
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
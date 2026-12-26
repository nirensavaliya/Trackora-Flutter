import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/attendance_policy_model.dart';

class AttendancePolicyProvider extends ChangeNotifier {
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';
  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  static const int _pageSize = 20;

  List<AttendancePolicy> _items = [];
  String query = '';
  bool isLoading = false;
  String? error;
  bool _reloadAgain = false;

  List<AttendancePolicy> get items {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items.where((e) => e.name.toLowerCase().contains(q)).toList();
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  // ───────────── New / Edit form ─────────────

  final nameController = TextEditingController();
  final lateMarksController = TextEditingController();
  final overtimeAfterController = TextEditingController();
  final minOvertimeController = TextEditingController();

  LatePenalty lateMarkPenalty = LatePenalty.halfDay;
  MissedPunch missedPunchAs = MissedPunch.presentPending;
  FullDayBasis fullDayBasis = FullDayBasis.gross;
  bool earlyGoingCountsAsLate = false;
  bool absentIfNoPunch = true;
  bool sandwichWeeklyOff = false;
  bool isDefault = false;
  bool isSaving = false;
  bool isAssigning = false;
  bool isLoadingAssign = false;
  String? assignError;
  List<PolicyBranchOption> branches = [];
  List<PolicyEmployeeOption> employees = [];
  String? _editingId;

  /// Dialog kholne se pehle call karein. [policy] null ho to naya form.
  void initForm([AttendancePolicy? policy]) {
    _editingId = policy?.id;
    nameController.text = policy?.name ?? '';
    lateMarksController.text = '${policy?.lateMarksAllowed ?? 3}';
    overtimeAfterController.text = '${policy?.overtimeAfterMinutes ?? 30}';
    minOvertimeController.text = '${policy?.minOvertimeMinutes ?? 30}';
    lateMarkPenalty = policy?.lateMarkPenalty ?? LatePenalty.halfDay;
    missedPunchAs = policy?.missedPunchAs ?? MissedPunch.presentPending;
    fullDayBasis = policy?.fullDayBasis ?? FullDayBasis.gross;
    earlyGoingCountsAsLate = policy?.earlyGoingCountsAsLate ?? false;
    absentIfNoPunch = policy?.absentIfNoPunch ?? true;
    sandwichWeeklyOff = policy?.sandwichWeeklyOff ?? false;
    isDefault = policy?.isDefault ?? false;
    isSaving = false;
  }

  void setPenalty(LatePenalty value) {
    lateMarkPenalty = value;
    notifyListeners();
  }

  void setMissedPunch(MissedPunch value) {
    missedPunchAs = value;
    notifyListeners();
  }

  void setBasis(FullDayBasis value) {
    fullDayBasis = value;
    notifyListeners();
  }

  void setEarlyGoing(bool value) {
    earlyGoingCountsAsLate = value;
    notifyListeners();
  }

  void setAbsentIfNoPunch(bool value) {
    absentIfNoPunch = value;
    notifyListeners();
  }

  void setSandwich(bool value) {
    sandwichWeeklyOff = value;
    notifyListeners();
  }

  void setDefault(bool value) {
    isDefault = value;
    notifyListeners();
  }

  Map<String, dynamic> _body() => {
    'name': nameController.text.trim(),
    'lateMarksAllowed': int.parse(lateMarksController.text.trim()),
    'lateMarkPenalty': lateMarkPenalty.api,
    'earlyGoingCountsAsLate': earlyGoingCountsAsLate,
    'absentIfNoPunch': absentIfNoPunch,
    'missedPunchAs': missedPunchAs.api,
    'sandwichWeeklyOff': sandwichWeeklyOff,
    'overtimeAfterMinutes': int.parse(overtimeAfterController.text.trim()),
    'minOvertimeMinutes': int.parse(minOvertimeController.text.trim()),
    'fullDayBasis': fullDayBasis.api,
    'isDefault': isDefault,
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
        final all = <AttendancePolicy>[];
        var page = 1;
        while (true) {
          final data = _data(
            await ApiService().getRequest(
              '${ApiConstants.attendancePolicies}'
              '?page=$page&pageSize=$_pageSize',
              headers: _headers,
            ),
          );
          final list = (data['items'] as List? ?? [])
              .map(
                (e) => AttendancePolicy.fromJson(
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
    isSaving = true;
    notifyListeners();

    try {
      final body = _body();
      debugPrint('POLICY BODY = $body');

      final response = _editingId == null
          ? await ApiService().postRequest(
              ApiConstants.attendancePolicies,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.attendancePolicies}/$_editingId',
              data: body,
              headers: _headers,
            );
      _data(response);

      // Default badalne par doosri policy bhi badalti hai.
      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<void> loadAssignOptions() async {
    isLoadingAssign = true;
    assignError = null;
    branches = [];
    employees = [];
    notifyListeners();

    try {
      final branchResponse = await ApiService().getRequest(
        ApiConstants.branches,
        headers: _headers,
      );
      debugPrint('POLICY BRANCH STATUS: ${branchResponse.statusCode}');
      debugPrint('POLICY BRANCH BODY: ${branchResponse.data}');
      branches = [
        for (final item in _list(branchResponse))
          if (item is Map && (item['id']?.toString() ?? '').isNotEmpty)
            PolicyBranchOption.fromJson(item),
      ];

      final employeeResponse = await ApiService().getRequest(
        ApiConstants.employees,
        headers: _headers,
      );
      debugPrint('POLICY EMPLOYEE STATUS: ${employeeResponse.statusCode}');
      debugPrint('POLICY EMPLOYEE BODY: ${employeeResponse.data}');
      employees = [
        for (final item in _list(employeeResponse))
          if (item is Map && (item['id']?.toString() ?? '').isNotEmpty)
            PolicyEmployeeOption.fromJson(item),
      ];
    } catch (e) {
      assignError = _message(e);
      debugPrint('POLICY ASSIGN LOAD ERROR: $e');
    } finally {
      isLoadingAssign = false;
      notifyListeners();
    }
  }

  Future<String?> assign({
    required String policyId,
    required List<String> branchIds,
    required List<String> employeeIds,
  }) async {
    if (isAssigning) return 'Assignment is already saving';
    isAssigning = true;
    notifyListeners();
    try {
      final body = {
        'policyId': policyId,
        'branchIds': branchIds,
        'employeeIds': employeeIds,
      };
      debugPrint('POLICY ASSIGN BODY: $body');
      final response = await ApiService().putRequest(
        ApiConstants.attendancePolicyAssignments,
        data: body,
        headers: _headers,
      );
      debugPrint('POLICY ASSIGN STATUS: ${response.statusCode}');
      debugPrint('POLICY ASSIGN BODY: ${response.data}');
      _data(response);
      await load();
      return null;
    } catch (e) {
      debugPrint('POLICY ASSIGN ERROR: $e');
      return _message(e);
    } finally {
      isAssigning = false;
      notifyListeners();
    }
  }

  List<dynamic> _list(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    final failed = body is Map && body['success'] == false;
    if (code < 200 || code >= 300 || failed) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }
    final data = body is Map ? body['data'] : body;
    if (data is List) return data;
    if (data is Map && data['items'] is List) return data['items'] as List;
    return const [];
  }

  Future<String?> delete(AttendancePolicy policy) async {
    try {
      _data(
        await ApiService().deleteRequest(
          '${ApiConstants.attendancePolicies}/${policy.id}',
          headers: _headers,
        ),
      );
      _items = _items.where((e) => e.id != policy.id).toList();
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
    debugPrint('POLICY ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    nameController.dispose();
    lateMarksController.dispose();
    overtimeAfterController.dispose();
    minOvertimeController.dispose();
    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);

  final String message;
}

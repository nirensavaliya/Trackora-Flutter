import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/employee_model.dart';
import 'package:trackora/data/models/leave_detail_model.dart' hide Employee;
import 'package:trackora/data/models/leave_model.dart';
import 'package:trackora/data/models/leave_type_option.dart';

import '../../../data/models/leave_balance_model.dart';

class LeaveProvider extends ChangeNotifier {
  LeaveTypeOption? selectedType;
  DateTime? startDate;
  DateTime? endDate;
  final reasonController = TextEditingController();
  LeaveDetailModel? leaveDetailData;

  static const int _pageSize = 20;

  List<LeaveModel> leaves = [];
  List<Employee> employees = [];
  String? selectedEmployeeId;
  List<LeaveBalance> balances = [];
  List<PlatformFile> attachments = [];


  int _page = 0;
  int? _total;
  bool hasMore = true;
  bool loadingMore = false;
  int _requestToken = 0;

  bool loading = false;
  bool applying = false;
  bool assigning = false;
  bool loadingEmployees = false;
  String? actionBusyId;
  String? error;
  bool isLeaveDetailLoading = false;
  String? errorMessage;

  String? fromHalf; // null = full day
  String? toHalf;

  String get token => GetStorageData.readString(GetStorageData.token) ?? '';

  String get userRole =>
      (GetStorageData.readString(GetStorageData.userType) ?? '')
          .trim()
          .toUpperCase();

  bool get isUser => userRole == 'USER';

  bool get isHr => userRole == 'HR';

  bool get isAdmin => userRole == 'ADMIN';

  bool get isManager => isHr || isAdmin;

  bool get isSingleDay =>
      startDate != null &&
          endDate != null &&
          DateUtils.isSameDay(startDate, endDate);

  void setFromHalf(String? value) {
    fromHalf = (value == null || value.isEmpty) ? null : value;
    notifyListeners();
  }

  void setToHalf(String? value) {
    toHalf = (value == null || value.isEmpty) ? null : value;
    notifyListeners();
  }

  void seedBalances(List<LeaveBalance> cached) {
    if (balances.isEmpty && cached.isNotEmpty) balances = List.of(cached);
  }

  List<LeaveBalance> get myBalances {
    final userId =
        GetStorageData.readString(GetStorageData.userId)?.toString() ?? '';
    String? ownerOf(LeaveBalance b) =>
        b.employee?.userId ?? b.employee?.user?.id;
    final withOwner = balances.where((b) => ownerOf(b) != null);
    if (userId.isEmpty || withOwner.isEmpty) return balances;
    return withOwner.where((b) => ownerOf(b) == userId).toList();
  }

  Map<String, String>? _authHeaders() {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
      'Content-Type': 'application/json',
    };
  }

  String? _messageFromBody(dynamic body, String fallback) {
    if (body is Map) {
      return body['message']?.toString() ??
          body['error']?.toString() ??
          fallback;
    }
    return fallback;
  }

  void resetForm() {
    selectedType = null;
    selectedEmployeeId = null;
    startDate = null;
    endDate = null;
    reasonController.clear();
    attachments = [];
    fromHalf = null;
    toHalf = null;
    notifyListeners();
  }

  void setType(LeaveTypeOption? type) {
    selectedType = type;
    notifyListeners();
  }

  void setEmployeeId(String? id) {
    selectedEmployeeId = id;
    notifyListeners();
  }

  void setStartDate(DateTime date) {
    startDate = date;
    if (endDate != null && endDate!.isBefore(date)) {
      endDate = date;
    }
    notifyListeners();
  }

  void setEndDate(DateTime date) {
    endDate = date;
    notifyListeners();
  }

  String? validate({bool requireEmployee = false}) {
    if (requireEmployee &&
        (selectedEmployeeId == null || selectedEmployeeId!.isEmpty)) {
      return 'Select employee';
    }
    if (selectedType == null) return 'Select leave type';
    if (startDate == null) return 'Select start date';
    if (endDate == null) return 'Select end date';
    if (endDate!.isBefore(startDate!)) {
      return 'End date cannot be before start date';
    }
    if (reasonController.text.trim().isEmpty) return 'Enter a reason';
    return null;
  }

  Future<void> loadRequests() => _loadRequestsPage(reset: true);

  Future<void> loadMoreRequests() async {
    if (loading || loadingMore || !hasMore) return;
    await _loadRequestsPage(reset: false);
  }

  Future<void> _loadRequestsPage({required bool reset}) async {
    final headers = _authHeaders();
    if (headers == null) {
      error = 'Please login again';
      notifyListeners();
      return;
    }

    final token = reset ? ++_requestToken : _requestToken;
    final page = reset ? 1 : _page + 1;
    if (reset) {
      loading = true;
      error = null;
    } else {
      loadingMore = true;
    }
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.leaveRequests,
        queryParams: {'page': page, 'pageSize': _pageSize},
        headers: headers,
      );
      if (token != _requestToken) return;
      final body = response.data;
      debugPrint('LEAVE REQUESTS STATUS: ${response.statusCode}');
      debugPrint('LEAVE REQUESTS BODY: $body');

      if (body is Map && body['success'] == true) {
        final data = body['data'];
        final items = data is Map ? data['items'] : data;
        final parsed = items is List
            ? items
                  .whereType<Map>()
                  .map((e) => LeaveModel.fromJson(Map<String, dynamic>.from(e)))
                  .toList()
            : <LeaveModel>[];
        leaves = reset ? parsed : [...leaves, ...parsed];
        _page = page;
        _total = data is Map ? int.tryParse('${data['total']}') : null;
        hasMore = _total != null
            ? leaves.length < _total!
            : parsed.length >= _pageSize;
        error = null;
      } else if (reset) {
        error = _messageFromBody(body, 'Could not load leaves');
      }
    } catch (e) {
      if (token != _requestToken) return;
      debugPrint('LEAVE REQUESTS ERROR: $e');
      if (reset) error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (token == _requestToken) {
        loading = false;
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadEmployees({bool force = false}) async {
    if (!isManager) return;
    if (loadingEmployees) return;
    if (!force && employees.isNotEmpty) return;

    final headers = _authHeaders();
    if (headers == null) return;

    loadingEmployees = true;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.getEmployees,
        headers: headers,
      );
      final body = response.data;
      debugPrint('EMPLOYEES STATUS: ${response.statusCode}');
      debugPrint('EMPLOYEES BODY: $body');

      if (body is Map && body['success'] == true) {
        final parsed = EmployeeResponse.fromJson(
          Map<String, dynamic>.from(body),
        );
        employees = parsed.data ?? [];
      } else if (response.statusCode == 200 && body is Map) {
        final parsed = EmployeeResponse.fromJson(
          Map<String, dynamic>.from(body),
        );
        employees = parsed.data ?? [];
      }
    } catch (e) {
      debugPrint('EMPLOYEES ERROR: $e');
    } finally {
      loadingEmployees = false;
      notifyListeners();
    }
  }

  Future<void> loadBalances() async {
    final headers = _authHeaders();
    if (headers == null) return;

    try {
      final response = await ApiService().getRequest(
        ApiConstants.leaveBalance,
        headers: headers,
      );
      final body = response.data;
      debugPrint('LEAVE BALANCES STATUS: ${response.statusCode}');
      debugPrint('LEAVE BALANCES BODY: $body');

      if (body is Map && body['success'] == true) {
        final data = body['data'];
        final items = data is Map ? (data['items'] ?? data['balances']) : data;
        if (items is List) {
          balances = items
              .whereType<Map>()
              .map((e) => LeaveBalance.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('LEAVE BALANCES ERROR: $e');
    }
  }

  Future<String?> applyLeave() async {
    final validation = validate();
    if (validation != null) return validation;

    final headers = _authHeaders();
    if (headers == null) return 'Please login again';

    applying = true;
    notifyListeners();

    try {
      final payload = <String, dynamic>{
        'leaveTypeId': selectedType!.id,
        'fromDate': LeaveModel.apiDate(startDate!),
        'toDate': LeaveModel.apiDate(endDate!),
        'reason': reasonController.text.trim(),
      };
      if (selectedType!.allowHalfDay) {
        if (fromHalf != null) payload['fromHalf'] = fromHalf;
        final end = isSingleDay ? fromHalf : toHalf;
        if (end != null) payload['toHalf'] = end;
      }
      // Managers applying on behalf of someone via Apply still use leaveRequests.
      if (isManager &&
          selectedEmployeeId != null &&
          selectedEmployeeId!.isNotEmpty) {
        payload['employeeId'] = selectedEmployeeId;
      }
      if (attachments.isNotEmpty) {
        final urls = <String>[];
        for (final file in attachments) {
          urls.add(await _uploadFile(file, headers['Authorization']!));
        }
        payload['attachments'] = urls;
      }
      debugPrint('LEAVE APPLY REQUEST: $payload');

      final response = await ApiService().postRequest(
        ApiConstants.leaveRequests,
        headers: headers,
        data: payload,
      );
      final body = response.data;
      debugPrint('LEAVE APPLY STATUS: ${response.statusCode}');
      debugPrint('LEAVE APPLY BODY: $body');

      if (body is Map && body['success'] == true) {
        resetForm();
        await loadRequests();
        await loadBalances();
        return null;
      }

      return _messageFromBody(body, 'Could not apply leave');
    } catch (e) {
      debugPrint('LEAVE APPLY ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      applying = false;
      notifyListeners();
    }
  }

  Future<String?> assignLeave() async {
    final validation = validate(requireEmployee: true);
    if (validation != null) return validation;

    final headers = _authHeaders();
    if (headers == null) return 'Please login again';

    assigning = true;
    notifyListeners();

    try {
      final payload = {
        'employeeId': selectedEmployeeId,
        'leaveTypeId': selectedType!.id,
        'fromDate': LeaveModel.apiDate(startDate!),
        'toDate': LeaveModel.apiDate(endDate!),
        'reason': reasonController.text.trim(),
      };
      debugPrint('LEAVE ASSIGN REQUEST: $payload');

      final response = await ApiService().postRequest(
        ApiConstants.assignLeave,
        headers: headers,
        data: payload,
      );
      final body = response.data;
      debugPrint('LEAVE ASSIGN STATUS: ${response.statusCode}');
      debugPrint('LEAVE ASSIGN BODY: $body');

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          body is Map &&
          body['success'] == true) {
        resetForm();
        await loadRequests();
        await loadBalances();
        return null;
      }

      return _messageFromBody(body, 'Could not assign leave');
    } catch (e) {
      debugPrint('LEAVE ASSIGN ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      assigning = false;
      notifyListeners();
    }
  }

  Future<String?> cancelLeave(String id) async {
    final headers = _authHeaders();
    if (headers == null) return 'Please login again';

    actionBusyId = id;
    notifyListeners();

    try {
      debugPrint('LEAVE CANCEL REQUEST: $id');
      final response = await ApiService().postRequest(
        ApiConstants.leaveRequestCancel(id),
        headers: headers,
      );
      final body = response.data;
      debugPrint('LEAVE CANCEL STATUS: ${response.statusCode}');
      debugPrint('LEAVE CANCEL BODY: $body');

      if (body is Map && body['success'] == true) {
        await loadRequests();
        await loadBalances();
        return null;
      }

      return _messageFromBody(body, 'Could not cancel leave');
    } catch (e) {
      debugPrint('LEAVE CANCEL ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      actionBusyId = null;
      notifyListeners();
    }
  }

  Future<String?> approveLeave(String id) async {
    final headers = _authHeaders();
    if (headers == null) return 'Please login again';

    actionBusyId = id;
    notifyListeners();

    try {
      debugPrint('LEAVE APPROVE REQUEST: $id');
      final response = await ApiService().postRequest(
        ApiConstants.leaveRequestApprove(id),
        headers: headers,
      );
      final body = response.data;
      debugPrint('LEAVE APPROVE STATUS: ${response.statusCode}');
      debugPrint('LEAVE APPROVE BODY: $body');

      if (body is Map && body['success'] == true) {
        await loadRequests();
        await loadBalances();
        return null;
      }

      return _messageFromBody(body, 'Could not approve leave');
    } catch (e) {
      debugPrint('LEAVE APPROVE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      actionBusyId = null;
      notifyListeners();
    }
  }

  Future<String?> rejectLeave(String id) async {
    final headers = _authHeaders();
    if (headers == null) return 'Please login again';

    actionBusyId = id;
    notifyListeners();

    try {
      debugPrint('LEAVE REJECT REQUEST: $id');
      final response = await ApiService().postRequest(
        ApiConstants.leaveRequestReject(id),
        headers: headers,
      );
      final body = response.data;
      debugPrint('LEAVE REJECT STATUS: ${response.statusCode}');
      debugPrint('LEAVE REJECT BODY: $body');

      if (body is Map && body['success'] == true) {
        await loadRequests();
        await loadBalances();
        return null;
      }

      return _messageFromBody(body, 'Could not reject leave');
    } catch (e) {
      debugPrint('LEAVE REJECT ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      actionBusyId = null;
      notifyListeners();
    }
  }

  Future<bool> leaveDetail(String leaveId) async {
    isLeaveDetailLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      debugPrint('OPEN LEAVE DETAIL API');
      debugPrint('LEAVE ID = $leaveId');

      final headers = _authHeaders() ?? {'Authorization': 'Bearer $token'};
      final response = await ApiService().getRequest(
        '${ApiConstants.leaveRequests}/$leaveId',
        headers: headers,
      );

      debugPrint('LEAVE DETAIL STATUS = ${response.statusCode}');
      debugPrint('LEAVE DETAIL RESPONSE = ${response.data}');

      if (response.statusCode == 200) {
        final body = response.data;
        if (body is Map) {
          leaveDetailData = LeaveDetailModel.fromJson(
            Map<String, dynamic>.from(body),
          );
        }
        return leaveDetailData?.data != null;
      }

      errorMessage = 'Unable to load leave details';
      return false;
    } catch (e) {
      debugPrint('LEAVE DETAIL ERROR = $e');
      errorMessage = e.toString();
      return false;
    } finally {
      isLeaveDetailLoading = false;
      notifyListeners();
    }
  }

  Future<void> pickAttachments() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (files.isEmpty) return; // user cancelled

    attachments = [...attachments, ...files.where((f) => f.path != null)];
    notifyListeners();
  }

  void removeAttachment(PlatformFile file) {
    attachments = attachments.where((f) => f != file).toList();
    notifyListeners();
  }

  Future<String> _uploadFile(PlatformFile file, String auth) async {
    final response = await ApiService().postRequest(
      ApiConstants.upload,
      headers: {'Authorization': auth, 'accept': 'application/json'},
      data: FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path!, filename: file.name),
      }),
      receiveTimeout: const Duration(seconds: 60),
    );
    final body = response.data;
    debugPrint('UPLOAD BODY: $body');

    if (body is Map && body['success'] == true) {
      final data = body['data'];
      final value = data is Map ? (data['url'] ?? data['key']) : data;
      if (value is String && value.isNotEmpty) return value;
    }
    throw Exception(_messageFromBody(body, 'Could not upload ${file.name}'));
  }

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }
}

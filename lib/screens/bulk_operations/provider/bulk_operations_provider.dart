import 'dart:math';

import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';
import 'package:trackora/data/models/employee_model.dart';
import 'package:trackora/data/models/bulk_update_model.dart';

class BulkAssignmentOption {
  final String id;
  final String name;

  const BulkAssignmentOption({required this.id, required this.name});
}

class BulkOperationsProvider extends ChangeNotifier {
  final EmployeeProvider employeeProvider;

  BulkOperationsProvider({required this.employeeProvider});

  static const int _batchSize = 300; // API limit per request

  List<Employee> employees = [];
  final Set<String> selectedIds = {};

  bool isLoading = false;
  String? error;
  String searchQuery = '';

  bool isLoadingOptions = false;
  String? optionsError;
  List<BulkAssignmentOption> assignmentOptions = [];

  bool isSubmitting = false;

  bool _isFetching = false;
  String? _optionsType; // type the dialog is currently asking for
  final Map<String, List<BulkAssignmentOption>> _optionsCache = {};

  String get _token =>
      GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

  Map<String, String> get _authHeader {
    final token = _token;
    return token.isEmpty ? {} : {'Authorization': 'Bearer $token'};
  }

  List<Employee> get filteredEmployees {
    if (searchQuery.trim().isEmpty) return employees;

    final query = searchQuery.toLowerCase().trim();

    return employees.where((employee) {
      return [
        employee.user?.name,
        employee.employeeCode,
        employee.punchCode,
        employee.department?.name,
        employee.subDepartmentName,
        employee.designation,
        employee.workerTypeName,
        employee.reportingManager,
      ].any((value) => (value ?? '').toLowerCase().contains(query));
    }).toList();
  }

  int get selectedCount => selectedIds.length;

  bool get isAllSelected =>
      filteredEmployees.isNotEmpty &&
      filteredEmployees.every((employee) => selectedIds.contains(employee.id));

  /// [silent] refreshes the list without the full screen spinner.
  Future<void> loadEmployees({
    bool refresh = false,
    bool silent = false,
  }) async {
    if (_isFetching) return;
    _isFetching = true;

    if (!silent) _optionsCache.clear();
    isLoading = !silent;
    error = null;
    notifyListeners();

    try {
      await employeeProvider.getEmployees();

      employees = (employeeProvider.employeeResponse?.data ?? [])
          .where((employee) => employee.id != null && employee.id!.isNotEmpty)
          .toList();

      selectedIds.removeWhere(
        (id) => !employees.any((employee) => employee.id == id),
      );
    } catch (e) {
      // A failed background refresh keeps the current list on screen.
      if (!silent) error = e.toString();
    } finally {
      _isFetching = false;
      isLoading = false;
      notifyListeners();
    }
  }

  void searchEmployees(String value) {
    searchQuery = value;
    notifyListeners();
  }

  void toggleEmployee(String id, bool selected) {
    selected ? selectedIds.add(id) : selectedIds.remove(id);
    notifyListeners();
  }

  void toggleSelectAll() {
    final ids = filteredEmployees.map((e) => e.id).whereType<String>();
    if (isAllSelected) {
      selectedIds.removeAll(ids.toList());
    } else {
      selectedIds.addAll(ids.toList());
    }
    notifyListeners();
  }

  void clearSelection() {
    selectedIds.clear();
    notifyListeners();
  }

  Future<void> loadAssignmentOptions(String assignmentType) async {
    _optionsType = assignmentType;
    optionsError = null;

    // Already fetched once: show it immediately.
    final cached = _optionsCache[assignmentType];
    assignmentOptions = cached ?? [];
    isLoadingOptions = cached == null;
    notifyListeners();
    if (cached != null) return;

    try {
      // Reporting managers come from the employee list.
      if (assignmentType == 'Reporting Manager') {
        // Only block "own manager" when a single person is selected. With
        // several selected, the server checks each one and reports failures.
        final excludedId = selectedIds.length == 1 ? selectedIds.first : null;

        assignmentOptions =
            employees.where((e) => e.id != excludedId).map((e) {
              final name = e.user?.name?.trim() ?? '';
              final code = e.employeeCode?.trim() ?? '';
              return BulkAssignmentOption(
                id: e.id!,
                name: name.isEmpty
                    ? (code.isEmpty ? 'Employee' : code)
                    : (code.isEmpty ? name : '$name ($code)'),
              );
            }).toList()..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
      } else {
        final response = await ApiService().getRequest(
          _assignmentEndpoint(assignmentType),
          headers: _authHeader,
        );

        dynamic data = response.data;
        if (data is Map) data = data['data'] ?? data['items'];
        if (data is Map) data = data['items'] ?? data['data'];

        if (data is List) {
          final options = data
              .whereType<Map>()
              .map((map) {
                final id = map['id'] ?? map['_id'] ?? map['value'];
                final name =
                    map['name'] ??
                    map['label'] ??
                    map['title'] ??
                    map['displayName'] ??
                    map['code'];
                if (id == null || name == null) return null;
                return BulkAssignmentOption(
                  id: id.toString(),
                  name: name.toString(),
                );
              })
              .whereType<BulkAssignmentOption>()
              .toList();

          if (options.isNotEmpty) _optionsCache[assignmentType] = options;
          // Ignore a late reply for a dialog that was already closed.
          if (_optionsType == assignmentType) assignmentOptions = options;
        }
      }
    } catch (e) {
      if (_optionsType == assignmentType) {
        optionsError = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (_optionsType == assignmentType) {
        isLoadingOptions = false;
        notifyListeners();
      }
    }
  }

  /// POST /bulk/employees. Throws if nothing could be sent.
  Future<BulkUpdateResponse> bulkAssign({
    required String assignmentType,
    required String valueId,
  }) async {
    if (isSubmitting) throw Exception('An update is already in progress');

    final field = _changeField(assignmentType);
    final ids = selectedIds.toList();
    if (ids.isEmpty) throw Exception('No employees selected');

    isSubmitting = true;
    notifyListeners();

    var done = 0;
    var failed = 0;
    final results = <BulkUpdateResult>[];

    try {
      for (var start = 0; start < ids.length; start += _batchSize) {
        final batch = ids.sublist(start, min(start + _batchSize, ids.length));
        try {
          final response = await _send(
            BulkUpdateRequest(
              employeeIds: batch,
              changes: {field: valueId},
              effectiveDate: DateTime.now(),
            ),
          );
          done += response.done;
          failed += response.failed;
          results.addAll(response.results);
        } catch (e) {
          if (start == 0) rethrow;
          // Earlier batches already saved, so report the rest as failed.
          final rest = ids.sublist(start);
          failed += rest.length;
          final message = e.toString().replaceFirst('Exception: ', '');
          results.addAll(
            rest.map(
              (id) =>
                  BulkUpdateResult(employeeId: id, ok: false, message: message),
            ),
          );
          break;
        }
      }

      // Keep only failed employees selected, so they can be retried.
      selectedIds.removeAll(
        results.where((r) => r.ok).map((r) => r.employeeId),
      );

      return BulkUpdateResponse(done: done, failed: failed, results: results);
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<BulkUpdateResponse> _send(BulkUpdateRequest request) async {
    // The timeout guarantees the dialog spinner always stops.
    final response = await ApiService()
        .postRequest(
          ApiConstants.bulkEmployees,
          data: request.toJson(),
          headers: _authHeader,
        )
        .timeout(
          const Duration(seconds: 30),
          onTimeout: () => throw Exception(
            'No response from server. Check the list before retrying.',
          ),
        );
    final body = response.data;
    final status = response.statusCode ?? 0;

    if (status < 200 ||
        status >= 300 ||
        body is! Map ||
        body['success'] != true ||
        body['data'] is! Map) {
      final message = body is Map ? body['message']?.toString() : null;
      throw Exception(
        message ??
            (status == 403
                ? 'You do not have permission to edit these employees'
                : 'Bulk update failed ($status)'),
      );
    }

    return BulkUpdateResponse.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }

  String _changeField(String type) {
    const fields = {
      'Reporting Manager': 'reportingManagerId',
      'Department': 'departmentId',
      'Designation': 'designationId',
      'Grade': 'gradeId',
      'Location': 'branchId',
      'Business Unit': 'businessUnitId',
      'Worker Type': 'workerTypeId',
    };
    return fields[type] ??
        (throw Exception('Unsupported assignment type: $type'));
  }

  String _assignmentEndpoint(String type) {
    switch (type) {
      case 'Department':
        return ApiConstants.departments;
      case 'Designation':
        return ApiConstants.designations;
      case 'Grade':
        return ApiConstants.grades;
      case 'Location':
        return ApiConstants.branches;
      case 'Business Unit':
        return ApiConstants.businessUnits;
      case 'Worker Type':
        return ApiConstants.workerTypes;
      default:
        throw Exception('Unsupported assignment type: $type');
    }
  }
}

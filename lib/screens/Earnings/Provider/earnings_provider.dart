import 'package:flutter/material.dart';

import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/earnings_model.dart';
import 'package:trackora/data/models/employee_model.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';

class EarningsProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  // EMPLOYEES
  List<Employee> employeeOptions = [];

  // EMPLOYEE EARNINGS CACHE
  final Map<String, EarningsModel> employeeEarnings = {};

  late int selectedYear;
  late int selectedMonth;

  bool isLoadingEmployees = false;
  bool isLoadingEarnings = false;

  String? errorMessage;
  String? employeeLoadError;

  int _requestId = 0;
  // CURRENT LOGGED-IN EMPLOYEE
  String get currentUserId =>
      GetStorageData.readString(GetStorageData.userId) ?? '';

  String get defaultEmployeeId {
    final currentEmployee = employeeOptions.where(
      (employee) => employee.user?.id == currentUserId,
    );

    return currentEmployee.isNotEmpty
        ? currentEmployee.first.id!
        : (employeeOptions.isNotEmpty ? employeeOptions.first.id! : '');
  }

  String getEmployeeDisplayName(Employee employee) {
    return employee.user?.id == currentUserId
        ? 'Me'
        : employee.user?.name ?? 'Unknown Employee';
  }

  EarningsProvider() {
    final now = DateTime.now();
    selectedYear = now.year;
    selectedMonth = now.month;
  }

  String get token => GetStorageData.readString(GetStorageData.token) ?? '';

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  };

  // LOAD EMPLOYEES

  Future<void> loadEmployees({
    required EmployeeProvider employeeProvider,
    List<Employee> employees = const [],
  }) async {
    isLoadingEmployees = true;
    employeeLoadError = null;
    errorMessage = null;

    employeeOptions = [];
    employeeEarnings.clear();

    notifyListeners();

    try {
      if (employees.isNotEmpty) {
        employeeOptions = employees
            .where((employee) => employee.id != null && employee.id!.isNotEmpty)
            .toList();
      } else {
        await employeeProvider.getEmployees();

        final employeesData = employeeProvider.employeeResponse?.data ?? [];

        employeeOptions = employeesData
            .where((employee) => employee.id != null && employee.id!.isNotEmpty)
            .toList();
      }

      if (employeeOptions.isEmpty) {
        employeeLoadError =
            employeeProvider.errorMessage ?? 'No employees found.';
      } else {
        await loadAllEmployeeEarnings();
      }
    } catch (e) {
      debugPrint('LOAD EMPLOYEES ERROR: $e');

      employeeLoadError = 'Unable to load employees. Please try again.';
    } finally {
      isLoadingEmployees = false;
      notifyListeners();
    }
  }

  // LOAD ALL EMPLOYEE EARNINGS
  Future<void> loadAllEmployeeEarnings() async {
    if (employeeOptions.isEmpty) return;

    final requestId = ++_requestId;
    final year = selectedYear;
    final month = selectedMonth;

    isLoadingEarnings = true;
    errorMessage = null;
    employeeEarnings.clear();

    notifyListeners();

    try {
      final results = await Future.wait(
        employeeOptions.map((employee) async {
          final employeeId = employee.id!;

          final result = await _getEmployeeEarnings(
            employeeId: employeeId,
            year: year,
            month: month,
          );

          return MapEntry(employeeId, result);
        }),
      );

      if (requestId != _requestId) return;

      int failedRequests = 0;

      for (final entry in results) {
        if (entry.value != null) {
          employeeEarnings[entry.key] = entry.value!;
        } else {
          failedRequests++;
        }
      }

      if (employeeEarnings.isEmpty && failedRequests > 0) {
        errorMessage = 'Unable to load employee earnings. Please try again.';
      } else if (failedRequests > 0) {
        errorMessage = 'Some employee earnings could not be loaded.';
      }
    } catch (e) {
      debugPrint('LOAD EMPLOYEE EARNINGS ERROR: $e');

      if (requestId == _requestId) {
        errorMessage = 'Unable to load employee earnings.';
      }
    } finally {
      if (requestId == _requestId) {
        isLoadingEarnings = false;
        notifyListeners();
      }
    }
  }

  // GET EMPLOYEE EARNINGS API

  Future<EarningsModel?> _getEmployeeEarnings({
    required String employeeId,
    required int year,
    required int month,
  }) async {
    try {
      final response = await _apiService.getRequest(
        ApiConstants.earnings,
        queryParams: {'employeeId': employeeId, 'year': year, 'month': month},
        headers: _headers,
      );

      final responseData = response.data;

      if (responseData is Map &&
          responseData['success'] == true &&
          responseData['data'] is Map) {
        return EarningsModel.fromJson(
          Map<String, dynamic>.from(responseData['data']),
        );
      }

      debugPrint(
        'EARNINGS API ERROR: '
        '${responseData is Map ? responseData['message'] : 'Invalid response'}',
      );

      return null;
    } catch (e) {
      debugPrint('FETCH EARNINGS ERROR: $e');
      return null;
    }
  }

  // FETCH SINGLE EMPLOYEE EARNINGS

  Future<bool> fetchEarnings({
    required String employeeId,
    int? year,
    int? month,
  }) async {
    final requestId = ++_requestId;

    isLoadingEarnings = true;
    errorMessage = null;

    notifyListeners();

    try {
      final result = await _getEmployeeEarnings(
        employeeId: employeeId,
        year: year ?? selectedYear,
        month: month ?? selectedMonth,
      );

      if (requestId != _requestId) return false;

      if (result != null) {
        employeeEarnings[employeeId] = result;
        return true;
      }

      errorMessage = 'Failed to fetch employee earnings.';
      return false;
    } catch (e) {
      debugPrint('FETCH EARNINGS ERROR: $e');

      if (requestId == _requestId) {
        errorMessage = 'Failed to fetch employee earnings.';
      }

      return false;
    } finally {
      if (requestId == _requestId) {
        isLoadingEarnings = false;
        notifyListeners();
      }
    }
  }

  // UPDATE PERIOD

  Future<void> changePeriod({int? year, int? month}) async {
    if (year != null) selectedYear = year;
    if (month != null) selectedMonth = month;

    await loadAllEmployeeEarnings();
  }

  // GET CACHED EMPLOYEE EARNINGS

  EarningsModel? getEmployeeEarnings(String employeeId) {
    return employeeEarnings[employeeId];
  }

  /// Returns null on success, otherwise the error message.
  Future<String?> saveOvertime({
    required String employeeId,
    required int year,
    required int month,
    required double hours,
  }) async {
    const fallback = 'Unable to save overtime hours.';
    try {
      final response = await _apiService.putRequest(
        '${ApiConstants.earnings}/overtime',
        data: {
          'employeeId': employeeId,
          'year': year,
          'month': month,
          'overtimeHours': hours == hours.roundToDouble() ? hours.toInt() : hours,
        },
        headers: _headers,
      );

      final body = response.data;
      if (body is! Map || body['success'] != true) {
        return body is Map ? body['message']?.toString() ?? fallback : fallback;
      }

      // Reload so net pay, components and ledger are up to date.
      if (year == selectedYear && month == selectedMonth) {
        final refreshed = await fetchEarnings(employeeId: employeeId);
        if (!refreshed) return 'Saved, but refresh failed. Pull down to reload.';
      }
      return null;
    } catch (e) {
      debugPrint('SAVE OVERTIME ERROR: $e');
      try {
        return (e as dynamic).response.data['message']?.toString() ?? fallback;
      } catch (_) {
        return fallback;
      }
    }
  }

  // CLEAR DATA

  void clearEarnings() {
    _requestId++;

    employeeOptions.clear();
    employeeEarnings.clear();

    errorMessage = null;
    employeeLoadError = null;

    isLoadingEmployees = false;
    isLoadingEarnings = false;

    notifyListeners();
  }
}

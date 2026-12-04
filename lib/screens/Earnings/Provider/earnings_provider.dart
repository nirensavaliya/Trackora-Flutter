import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/earnings_model.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';

class EarningsEmployeeOption {
  final String id;
  final String name;
  final String employeeCode;

  EarningsEmployeeOption({
    required this.id,
    required this.name,
    required this.employeeCode,
  });
}

class EarningsProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  // ------------------------------------------------------------
  // STATE
  // ------------------------------------------------------------

  List<EarningsEmployeeOption> employeeOptions = [];

  final Map<String, EarningsModel> employeeEarnings = {};

  EarningsModel? earnings;

  late int selectedYear;
  late int selectedMonth;

  bool isLoading = false;
  bool isLoadingEmployees = false;
  bool isLoadingEarnings = false;
  bool isUpdatingOvertime = false;

  String? errorMessage;
  String? employeeLoadError;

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

  // ------------------------------------------------------------
  // LOAD EMPLOYEES
  // ------------------------------------------------------------

  Future<void> loadEmployees({
    required EmployeeProvider employeeProvider,
    List<EarningsEmployeeOption> employees = const [],
  }) async {
    isLoadingEmployees = true;
    employeeLoadError = null;
    employeeOptions = [];
    employeeEarnings.clear();

    notifyListeners();

    try {
      if (employees.isNotEmpty) {
        employeeOptions = employees;
      } else {
        await employeeProvider.getEmployees();

        final employeesData = employeeProvider.employeeResponse?.data ?? [];

        employeeOptions = employeesData
            .where(
              (employee) =>
                  employee.id != null &&
                  employee.id!.isNotEmpty &&
                  employee.user?.role?.toUpperCase() == 'USER',
            )
            .map(
              (employee) => EarningsEmployeeOption(
                id: employee.id!,
                name: employee.user?.name ?? 'Unknown Employee',
                employeeCode: employee.employeeCode ?? '-',
              ),
            )
            .toList();

        if (employeeOptions.isEmpty) {
          employeeLoadError =
              employeeProvider.errorMessage ?? 'No employees found.';
        }
      }

      notifyListeners();

      if (employeeOptions.isNotEmpty) {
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

  // ------------------------------------------------------------
  // LOAD ALL EMPLOYEE EARNINGS
  // ------------------------------------------------------------

  Future<void> loadAllEmployeeEarnings() async {
    if (employeeOptions.isEmpty) return;

    isLoadingEarnings = true;
    employeeEarnings.clear();

    notifyListeners();

    try {
      for (final employee in employeeOptions) {
        final success = await fetchEarnings(
          employeeId: employee.id,
          year: selectedYear,
          month: selectedMonth,
        );

        if (success && earnings != null) {
          employeeEarnings[employee.id] = earnings!;
        }

        notifyListeners();
      }
    } catch (e) {
      debugPrint('LOAD EMPLOYEE OVERTIME ERROR: $e');
    } finally {
      isLoadingEarnings = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // CHANGE MONTH / YEAR
  // ------------------------------------------------------------

  Future<void> changePeriod({int? month, int? year}) async {
    if (month != null && (month < 1 || month > 12)) return;

    selectedMonth = month ?? selectedMonth;
    selectedYear = year ?? selectedYear;

    notifyListeners();

    await loadAllEmployeeEarnings();
  }

  // ------------------------------------------------------------
  // GET MONTHLY EARNINGS
  // ------------------------------------------------------------

  Future<bool> fetchEarnings({
    String? employeeId,
    required int year,
    required int month,
  }) async {
    isLoading = true;
    errorMessage = null;

    notifyListeners();

    try {
      final Map<String, dynamic> queryParams = {'year': year, 'month': month};

      if (employeeId != null && employeeId.isNotEmpty) {
        queryParams['employeeId'] = employeeId;
      }

      final response = await _apiService.getRequest(
        ApiConstants.earnings,
        queryParams: queryParams,
        headers: _headers,
      );

      final responseData = response.data;

      if (responseData != null && responseData['success'] == true) {
        final fetchedEarnings = EarningsModel.fromJson(responseData['data']);

        earnings = fetchedEarnings;

        if (employeeId != null && employeeId.isNotEmpty) {
          employeeEarnings[employeeId] = fetchedEarnings;
        }

        return true;
      } else {
        errorMessage = responseData?['message'] ?? 'Failed to fetch earnings.';

        return false;
      }
    } catch (e) {
      errorMessage = 'Unable to fetch earnings. Please try again.';

      debugPrint('Fetch Earnings Error: $e');

      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // PUT UPDATE OVERTIME
  // ------------------------------------------------------------

  Future<bool> updateOvertime({
    required String employeeId,
    required int year,
    required int month,
    required double overtimeHours,
  }) async {
    if (overtimeHours < 0) {
      errorMessage = 'Overtime hours cannot be negative.';
      notifyListeners();
      return false;
    }

    if (month < 1 || month > 12) {
      errorMessage = 'Please select a valid month.';
      notifyListeners();
      return false;
    }

    if (employeeId.isEmpty) {
      errorMessage = 'Employee ID is required.';
      notifyListeners();
      return false;
    }

    isUpdatingOvertime = true;
    errorMessage = null;

    notifyListeners();

    try {
      final response = await _apiService.putRequest(
        ApiConstants.overtime,
        data: {
          'employeeId': employeeId,
          'year': year,
          'month': month,
          'overtimeHours': overtimeHours,
        },
        headers: _headers,
      );

      final responseData = response.data;

      if (responseData != null && responseData['success'] == true) {
        final updatedEarnings = EarningsModel.fromJson(responseData['data']);

        earnings = updatedEarnings;
        employeeEarnings[employeeId] = updatedEarnings;

        return true;
      } else {
        errorMessage = responseData?['message'] ?? 'Failed to update overtime.';

        return false;
      }
    } catch (e) {
      errorMessage = 'Unable to update overtime. Please try again.';

      debugPrint('Update Overtime Error: $e');

      return false;
    } finally {
      isUpdatingOvertime = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // CLEAR EARNINGS DATA
  // ------------------------------------------------------------

  void clearEarnings() {
    earnings = null;
    employeeOptions.clear();
    employeeEarnings.clear();

    errorMessage = null;
    employeeLoadError = null;

    isLoading = false;
    isLoadingEmployees = false;
    isLoadingEarnings = false;
    isUpdatingOvertime = false;

    notifyListeners();
  }
}

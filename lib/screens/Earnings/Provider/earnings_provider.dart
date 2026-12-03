
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/earnings_model.dart';

class EarningsProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  EarningsModel? earnings;

  bool isLoading = false;
  bool isUpdatingOvertime = false;

  String? errorMessage;

  String get token =>
      GetStorageData.readString(GetStorageData.token) ?? '';

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  };

  // ==========================================
  // GET MONTHLY EARNINGS
  // ==========================================

  Future<bool> fetchEarnings({
    String? employeeId,
    required int year,
    required int month,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final Map<String, dynamic> queryParams = {
        'year': year,
        'month': month,
      };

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
        earnings = EarningsModel.fromJson(responseData['data']);
        return true;
      } else {
        errorMessage =
            responseData?['message'] ?? 'Failed to fetch earnings.';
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

  // ==========================================
  // PUT UPDATE OVERTIME
  // ==========================================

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
        earnings = EarningsModel.fromJson(responseData['data']);

        return true;
      } else {
        errorMessage =
            responseData?['message'] ?? 'Failed to update overtime.';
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

  // ==========================================
  // CLEAR EARNINGS DATA
  // ==========================================

  void clearEarnings() {
    earnings = null;
    errorMessage = null;
    isLoading = false;
    isUpdatingOvertime = false;
    notifyListeners();
  }
}

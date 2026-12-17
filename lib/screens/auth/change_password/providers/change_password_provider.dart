import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';

import '../../../../core/storage/local_storage.dart';

class ChangePasswordProvider extends ChangeNotifier {
  final formKey = GlobalKey<FormState>();

  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';


  bool obscureCurrent = true;
  bool obscureNew = true;
  bool obscureConfirm = true;

  bool isLoading = false;
  String? errorMessage;

  void toggleCurrentPassword() {
    obscureCurrent = !obscureCurrent;
    notifyListeners();
  }

  void toggleNewPassword() {
    obscureNew = !obscureNew;
    notifyListeners();
  }

  void toggleConfirmPassword() {
    obscureConfirm = !obscureConfirm;
    notifyListeners();
  }

  String? validateCurrentPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter current password';
    }
    return null;
  }

  String? validateNewPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter new password';
    }

    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }

    if (value == currentPasswordController.text) {
      return 'New password must be different';
    }

    return null;
  }

  // Confirm password validation (UI only)
  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != newPasswordController.text) {
      return 'Passwords do not match';
    }

    return null;
  }

  Future<bool> changePassword() async {
    if (!(formKey.currentState?.validate() ?? false)) {
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService().postRequest(
        ApiConstants.changePassword,
        data: {
          'currentPassword': currentPasswordController.text,
          'newPassword': newPasswordController.text,
        },headers: {
        'Authorization': 'Bearer $token',
      },
      );

      final body = response.data;

      final success =
          response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          (body is! Map || body['success'] != false);

      if (!success) {
        errorMessage =
            _messageFromBody(body) ??
            'Unable to change password. Please try again.';
        return false;
      }

      currentPasswordController.clear();
      newPasswordController.clear();
      confirmPasswordController.clear();

      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  String? _messageFromBody(dynamic body) {
    if (body is Map) {
      return body['message']?.toString() ?? body['error']?.toString();
    }
    return null;
  }

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }
}

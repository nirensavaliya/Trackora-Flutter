import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/app/routes.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/face/face_profile_store.dart';
import '../../../screens/home/providers/home_provider.dart';
import '../../../screens/approvals/providers/approval_provider.dart';
import '../../../screens/notifications/providers/notification_provider.dart';

enum LoginRole { admin, hr, user }

class LoginProvider extends ChangeNotifier {
  final formKey = GlobalKey<FormState>();
  final clientCode = TextEditingController(text: 'G123');
  final email = TextEditingController(text: 'admin@gelai.com');
  final password = TextEditingController();
  final forgotPasswordEmail = TextEditingController();

  bool obscure = true;
  bool isLoading = false;
  bool isForgotPasswordLoading = false;

  String? errorMessage;
  LoginRole selectedRole = LoginRole.admin;

  String get loginButtonLabel {
    switch (selectedRole) {
      case LoginRole.admin:
        return 'Login as Admin';
      case LoginRole.hr:
        return 'Login as HR';
      case LoginRole.user:
        return 'Login as User';
    }
  }

  void selectRole(LoginRole role) {
    if (selectedRole == role) return;
    selectedRole = role;
    notifyListeners();
  }

  void toggleObscure() {
    obscure = !obscure;
    notifyListeners();
  }

  String? validateClientCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter client code';
    }
    return null;
  }

  String? validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter email address';
    }
    final emailRegex = RegExp(r'^[\w.\-+]+@([\w-]+\.)+[\w-]{2,}$');
    if (!emailRegex.hasMatch(text)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  Future<void> onLogin(BuildContext context) async {
    FocusScope.of(context).unfocus();
    if (!(formKey.currentState?.validate() ?? false)) return;

    final success = await _login(
      clientCode: clientCode.text,
      email: email.text,
      password: password.text,
    );
    if (!context.mounted) return;

    if (success) {
      Fluttertoast.showToast(
        msg: 'Login successfully',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
      await Future.wait([
        context.read<HomeProvider>().refreshSession(),
        context.read<NotificationProvider>().load(),
        context.read<ApprovalProvider>().loadCount(),
      ]);
      if (!context.mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.homeScreen);
      return;
    }
    Fluttertoast.showToast(
      msg: errorMessage ?? 'Login failed. Please try again.',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.red.shade700,
      textColor: Colors.white,
    );
  }

  Future<bool> _login({
    required String clientCode,
    required String email,
    required String password,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService().postRequest(
        ApiConstants.login,
        data: {
          'clientCode': clientCode.trim(),
          'email': email.trim(),
          'password': password.trim(),
        },
      );

      final body = response.data;
      if (body is Map && body['success'] == true && body['data'] is Map) {
        final data = Map<String, dynamic>.from(body['data'] as Map);
        debugPrint('LOGIN DATA KEYS: ${data.keys.toList()}');
        final token =
            (data['token'] ?? data['access_token'] ?? data['accessToken'])
                ?.toString() ??
            '';
        final refreshToken =
            (data['refresh_token'] ?? data['refreshToken'] ?? data['refresh'])
                ?.toString() ??
            '';
        debugPrint(
          'LOGIN TOKEN FIELD: ${data.containsKey('token')
              ? 'token'
              : data.containsKey('access_token')
              ? 'access_token'
              : data.containsKey('accessToken')
              ? 'accessToken'
              : 'missing'}',
        );
        debugPrint(
          'LOGIN REFRESH FIELD: ${data.containsKey('refresh_token')
              ? 'refresh_token'
              : data.containsKey('refreshToken')
              ? 'refreshToken'
              : data.containsKey('refresh')
              ? 'refresh'
              : 'missing'}',
        );
        final user = data['user'] is Map
            ? Map<String, dynamic>.from(data['user'] as Map)
            : <String, dynamic>{};
        final tenant = data['tenant'] is Map
            ? Map<String, dynamic>.from(data['tenant'] as Map)
            : <String, dynamic>{};

        if (token.isEmpty) {
          errorMessage = 'Login failed. Token missing.';
          isLoading = false;
          notifyListeners();
          return false;
        }

        final newUserId = user['id']?.toString() ?? '';
        await _resetFaceIfUserChanged(newUserId);

        await GetStorageData.saveString(GetStorageData.token, token);
        if (refreshToken.isNotEmpty) {
          await GetStorageData.saveString(
            GetStorageData.refreshToken,
            refreshToken,
          );
        } else {
          await GetStorageData.removeData(GetStorageData.refreshToken);
        }
        await GetStorageData.saveString(
          GetStorageData.loginData,
          jsonEncode(data),
        );
        await GetStorageData.saveString(
          GetStorageData.userId,
          user['id']?.toString() ?? '',
        );
        await GetStorageData.saveString(
          GetStorageData.companyCode,
          tenant['clientCode']?.toString() ?? clientCode.trim(),
        );
        await GetStorageData.saveString(
          GetStorageData.userType,
          user['role']?.toString() ?? '',
        );

        isLoading = false;
        notifyListeners();
        return true;
      }

      errorMessage =
          _messageFromBody(body) ?? 'Login failed. Please try again.';
      isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> forgotPassword(BuildContext context) async {
    FocusScope.of(context).unfocus();

    final validationError = validateEmail(forgotPasswordEmail.text);

    if (validationError != null) {
      Fluttertoast.showToast(
        msg: validationError,
        backgroundColor: Colors.red.shade700,
        textColor: Colors.white,
      );
      return;
    }

    isForgotPasswordLoading = true;
    notifyListeners();

    try {
      final response = await ApiService().postRequest(
        ApiConstants.forgetPassword,
        data: {'email': forgotPasswordEmail.text.trim()},
      );

      final body = response.data;

      final success =
          response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          (body is! Map || body['success'] != false);

      Fluttertoast.showToast(
        msg: success
            ? (body is Map
                  ? body['message']?.toString() ??
                        'Password reset instructions sent successfully.'
                  : 'Password reset instructions sent successfully.')
            : _messageFromBody(body) ?? 'Unable to send reset instructions.',
        backgroundColor: success ? AppColors.appColor : Colors.red.shade700,
        textColor: Colors.white,
        toastLength: Toast.LENGTH_LONG,
      );
    } catch (e) {
      Fluttertoast.showToast(
        msg: e.toString().replaceFirst('Exception: ', ''),
        backgroundColor: Colors.red.shade700,
        textColor: Colors.white,
        toastLength: Toast.LENGTH_LONG,
      );
    } finally {
      isForgotPasswordLoading = false;
      notifyListeners();
    }
  }

  Future<void> _resetFaceIfUserChanged(String newUserId) async {
    final previousUserId = GetStorageData.readString(
      GetStorageData.userId,
    )?.toString();
    final registeredFor = GetStorageData.readString(
      GetStorageData.faceRegisteredUserId,
    )?.toString();
    final sameUser =
        previousUserId != null &&
        previousUserId.isNotEmpty &&
        previousUserId == newUserId &&
        registeredFor == newUserId;
    if (sameUser) return;

    print('FACE RESET for new user: $newUserId (was $previousUserId)');
    await GetStorageData.removeData(GetStorageData.faceRegistered);
    await GetStorageData.removeData(GetStorageData.faceRegisteredUserId);
    await FaceProfileStore.clear();
  }

  String? _messageFromBody(dynamic body) {
    if (body is Map) {
      return body['message']?.toString() ?? body['error']?.toString();
    }
    return null;
  }

  @override
  void dispose() {
    clientCode.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }
}

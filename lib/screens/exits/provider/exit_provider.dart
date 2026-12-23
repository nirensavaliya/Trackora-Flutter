import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/exit_model.dart';

import '../../../data/models/attendance_Response_Model.dart';
import '../../../data/models/resignation_model.dart';

class ExitProvider extends ChangeNotifier {
  List<ExitModel> exits = [];

  bool isLoading = false;
  String? errorMessage;
  List<ResignationModel> resignations = [];

  bool isResignationsLoading = false;
  String? resignationError;

  // Exit Settings
  int defaultNoticeDays = 30;
  int loginGraceDays = 30;

  Map<String, dynamic> noticeByType = {};

  bool isSettingsLoading = false;
  bool isSettingsSaving = false;
  bool hasLoadedSettings = false;
  String? settingsError;

  // Start Exit
  List<Employee> employees = [];

  bool isEmployeesLoading = false;
  String? employeesError;

  bool isStartingExit = false;
  String? startExitError;

  String get _token =>
      GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

  Map<String, String> get _authHeader {
    final token = _token;
    return token.isEmpty ? {} : {'Authorization': 'Bearer $token'};
  }

  Future<void> fetchExits() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.exits,
        headers: _authHeader,
      );

      final responseData = response.data;

      if (responseData['success'] == true) {
        final data = responseData['data'];

        // Supports both normal and paginated responses.
        final List<dynamic> items = data is List
            ? data
            : (data is Map ? data['items'] ?? [] : []);

        exits = items
            .map((item) => ExitModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } else {
        errorMessage = responseData['message'] ?? 'Unable to fetch exits.';
      }
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchResignations({
    String scope = 'team',
    String? status,
  }) async {
    isResignationsLoading = true;
    resignationError = null;
    notifyListeners();

    try {
      final query = <String, String>{
        'scope': scope,
        if (status != null && status.isNotEmpty) 'status': status,
      };

      final response = await ApiService().getRequest(
        '${ApiConstants.exitResignations}?${Uri(queryParameters: query).query}',
        headers: _authHeader,
      );

      final responseData = response.data;

      if (responseData['success'] == true) {
        final data = responseData['data'];

        final List<dynamic> items = data is List
            ? data
            : (data is Map ? data['items'] ?? [] : []);

        resignations = items
            .map(
              (item) =>
                  ResignationModel.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      } else {
        resignationError =
            responseData['message'] ?? 'Unable to fetch resignations.';
      }
    } catch (e) {
      resignationError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isResignationsLoading = false;
      notifyListeners();
    }
  }

  // GET /exit/settings
  Future<void> fetchExitSettings() async {
    isSettingsLoading = true;
    settingsError = null;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.exitSettings,
        headers: _authHeader,
      );

      final responseData = response.data;

      if (responseData['success'] == true) {
        final data = Map<String, dynamic>.from(responseData['data'] ?? {});

        defaultNoticeDays = (data['defaultNoticeDays'] as num?)?.toInt() ?? 30;

        loginGraceDays = (data['loginGraceDays'] as num?)?.toInt() ?? 30;

        noticeByType = Map<String, dynamic>.from(data['noticeByType'] ?? {});

        hasLoadedSettings = true;
      } else {
        settingsError =
            responseData['message'] ?? 'Unable to fetch exit settings.';
      }
    } catch (e) {
      settingsError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSettingsLoading = false;
      notifyListeners();
    }
  }

  // PUT /exit/settings
  Future<bool> updateExitSettings({
    required int defaultNoticeDays,
    required int loginGraceDays,
  }) async {
    isSettingsSaving = true;
    settingsError = null;
    notifyListeners();

    try {
      final response = await ApiService().putRequest(
        ApiConstants.exitSettings,
        data: {
          'defaultNoticeDays': defaultNoticeDays,
          'loginGraceDays': loginGraceDays,
          'noticeByType': noticeByType,
        },
        headers: _authHeader,
      );

      final responseData = response.data;

      if (responseData['success'] == true) {
        final data = responseData['data'];

        if (data is Map) {
          this.defaultNoticeDays =
              (data['defaultNoticeDays'] as num?)?.toInt() ?? defaultNoticeDays;

          this.loginGraceDays =
              (data['loginGraceDays'] as num?)?.toInt() ?? loginGraceDays;

          if (data['noticeByType'] is Map) {
            noticeByType = Map<String, dynamic>.from(data['noticeByType']);
          }
        } else {
          this.defaultNoticeDays = defaultNoticeDays;
          this.loginGraceDays = loginGraceDays;
        }

        return true;
      } else {
        settingsError =
            responseData['message'] ?? 'Unable to save exit settings.';
        return false;
      }
    } catch (e) {
      settingsError = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isSettingsSaving = false;
      notifyListeners();
    }
  }
}

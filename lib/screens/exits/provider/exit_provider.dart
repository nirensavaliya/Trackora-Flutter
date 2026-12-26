import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/exit_model.dart';

import '../../../data/models/attendance_Response_Model.dart';
import '../../../data/models/exit_start_model.dart';
import '../../../data/models/exit_task_model.dart';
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

  List<ExitTaskModel> exitTasks = [];
  bool isExitTasksLoading = false;
  String? exitTasksError;
  String? _tasksEmployeeId;
  String? updatingTaskId;
  String? updateTaskError;

  List<ExitReason> exitReasons = [];
  bool isExitReasonsLoading = false;
  String? exitReasonsError;

  String? revertingEmployeeId;
  String? revertExitError;

  String? rejoiningEmployeeId;
  String? rejoinError;

  String? fullFinalWarning;
  String? _fnfEmployeeId;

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

  Future<void> fetchExitReasons() async {
    isExitReasonsLoading = true;
    exitReasonsError = null;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.exitReasons,
        headers: _authHeader,
      );

      final body = response.data;

      if (body['success'] == true) {
        final data = body['data'];
        final List<dynamic> items = data is List
            ? data
            : (data is Map ? data['items'] ?? [] : []);

        exitReasons = items
            .map((e) => ExitReason.fromJson(Map<String, dynamic>.from(e)))
            .where((r) => r.id.isNotEmpty)
            .toList();
      } else {
        exitReasonsError = body['message']?.toString();
      }
    } catch (e) {
      exitReasonsError = 'Unable to load exit reasons.';
      debugPrint('Exit Reasons Error: $e');
    } finally {
      isExitReasonsLoading = false;
      notifyListeners();
    }
  }

  Future<bool> revertExit(String employeeId) async {
    if (revertingEmployeeId != null) return false; // one at a time

    revertingEmployeeId = employeeId;
    revertExitError = null;
    notifyListeners();

    try {
      final response = await ApiService().postRequest(
        ApiConstants.exitRevert(employeeId),
        data: <String, dynamic>{},
        headers: _authHeader,
      );

      final body = response.data;
      if (body['success'] == true) {
        await fetchExits(); // moves the card to its new tab
        return true;
      }

      revertExitError = body['message']?.toString() ?? 'Unable to revert exit.';
      return false;
    } on DioException catch (e) {
      final body = e.response?.data;
      revertExitError = body is Map
          ? body['message']?.toString()
          : 'Unable to revert exit.';
      return false;
    } catch (e) {
      revertExitError = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      revertingEmployeeId = null;
      notifyListeners();
    }
  }

  Future<bool> rejoinEmployee(String employeeId) async {
    if (rejoiningEmployeeId != null) return false; // one at a time

    rejoiningEmployeeId = employeeId;
    rejoinError = null;
    notifyListeners();

    try {
      final response = await ApiService().postRequest(
        ApiConstants.exitRejoin(employeeId),
        data: <String, dynamic>{},
        headers: _authHeader,
      );

      final body = response.data;
      if (body['success'] == true) {
        await fetchExits(); // moves the card to the Rejoined tab
        return true;
      }

      rejoinError = body['message']?.toString() ?? 'Unable to rejoin employee.';
      return false;
    } on DioException catch (e) {
      final body = e.response?.data;
      rejoinError = body is Map
          ? body['message']?.toString()
          : 'Unable to rejoin employee.';
      return false;
    } catch (e) {
      rejoinError = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      rejoiningEmployeeId = null;
      notifyListeners();
    }
  }

  Future<bool> startExit(ExitStartModel model) async {
    isStartingExit = true;
    startExitError = null;
    notifyListeners();

    try {
      debugPrint('Start Exit Payload: ${model.toJson()}');

      final response = await ApiService().postRequest(
        ApiConstants.startExit,
        data: model.toJson(),
        headers: _authHeader,
      );

      final body = response.data;
      if (body['success'] == true) return true;

      startExitError = body['message']?.toString() ?? 'Unable to start exit.';
      return false;
    } on DioException catch (e) {
      final body = e.response?.data;
      startExitError = body is Map
          ? body['message']?.toString()
          : 'Unable to start exit.';
      return false;
    } catch (e) {
      startExitError = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isStartingExit = false;
      notifyListeners();
    }
  }

  Future<void> fetchExitTasks(String employeeId, {bool silent = false}) async {
    _tasksEmployeeId = employeeId;
    if (!silent) {
      exitTasks = [];
      isExitTasksLoading = true;
      updateTaskError = null;
    }
    exitTasksError = null;
    notifyListeners();

    try {
      final query = Uri(
        queryParameters: {'employeeId': employeeId, 'kind': 'EXIT'},
      ).query;

      final response = await ApiService().getRequest(
        '${ApiConstants.onboardingTasks}?$query',
        headers: _authHeader,
      );

      // Ignore a late reply for an employee who is no longer open
      if (_tasksEmployeeId != employeeId) return;

      final body = response.data;

      if (body['success'] == true) {
        final data = body['data'];
        final List<dynamic> items = data is List
            ? data
            : (data is Map ? data['items'] ?? [] : []);

        exitTasks = items
            .map((e) => ExitTaskModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        exitTasksError = body['message'] ?? 'Unable to fetch checklist.';
      }
    } catch (e) {
      if (_tasksEmployeeId != employeeId) return;
      exitTasksError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (_tasksEmployeeId == employeeId) {
        isExitTasksLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> updateExitTaskStatus({
    required String employeeId,
    required String taskId,
    required String status,
  }) async {
    if (updatingTaskId != null) return; // one update at a time

    updatingTaskId = taskId;
    updateTaskError = null;
    notifyListeners();

    try {
      final response = await ApiService().patchRequest(
        '${ApiConstants.onboardingTasks}/$taskId',
        data: {'status': status},
        headers: _authHeader,
      );

      final body = response.data;

      if (body['success'] == true) {
        if (_tasksEmployeeId == employeeId) {
          await fetchExitTasks(employeeId, silent: true);
        }
        await fetchExits();
      } else {
        updateTaskError = body['message'] ?? 'Unable to update task.';
      }
    } catch (e) {
      updateTaskError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      updatingTaskId = null;
      notifyListeners();
    }
  }

  Future<void> fetchFullFinal(String employeeId) async {
    _fnfEmployeeId = employeeId;
    fullFinalWarning = null; // clear the previous employee's message
    notifyListeners();

    String? warning;

    try {
      final response = await ApiService().getRequest(
        ApiConstants.exitFullFinal(employeeId),
        headers: _authHeader,
      );

      final body = response.data;
      if (body['success'] != true) warning = body['message']?.toString();
    } on DioException catch (e) {
      // A 400 reply arrives here
      final body = e.response?.data;
      warning = body is Map ? body['message']?.toString() : null;
    } catch (e) {
      warning = e.toString().replaceFirst('Exception: ', '');
    }

    if (_fnfEmployeeId != employeeId) return;

    fullFinalWarning = warning;
    notifyListeners();
  }
}

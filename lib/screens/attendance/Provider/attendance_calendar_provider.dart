import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/attendance_calendar_model.dart';

class AttendanceCalendarProvider extends ChangeNotifier {
  bool isLoading = false;
  String? errorMessage;
  String? holidayActionId;
  AttendanceCalendarData? calendar;
  OptionalHolidayMine? optionalHolidays;

  int year = DateTime.now().year;
  int month = DateTime.now().month;
  int _request = 0;

  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token)}',
  };

  String _message(dynamic body, String fallback) {
    if (body is Map) {
      final error = body['error'];
      return body['message']?.toString() ??
          (error is Map ? error['message']?.toString() : error?.toString()) ??
          fallback;
    }
    return fallback;
  }

  Future<void> load({int? year, int? month}) async {
    if (year != null) this.year = year;
    if (month != null) this.month = month;

    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final calendarResponse = await ApiService().getRequest(
        ApiConstants.attendanceCalendar,
        queryParams: {'year': this.year, 'month': this.month},
        headers: _headers,
      );
      if (calendarResponse.statusCode != 200 ||
          calendarResponse.data['success'] != true) {
        throw Exception(
          _message(calendarResponse.data, 'Unable to load attendance'),
        );
      }

      final data = calendarResponse.data['data'];
      if (data is! Map) {
        throw Exception('Unable to load attendance');
      }

      if (request != _request) return;
      calendar = AttendanceCalendarData.fromJson(
        Map<String, dynamic>.from(data),
      );
      isLoading = false;
      notifyListeners();

      try {
        final holidayResponse = await ApiService().getRequest(
          ApiConstants.optionalHolidaysMine,
          queryParams: {'year': DateTime.now().year},
          headers: _headers,
        );
        if (request != _request) return;
        if (holidayResponse.statusCode == 200 &&
            holidayResponse.data['success'] == true &&
            holidayResponse.data['data'] is Map) {
          optionalHolidays = OptionalHolidayMine.fromJson(
            Map<String, dynamic>.from(holidayResponse.data['data']),
          );
          notifyListeners();
        }
      } catch (e) {
        debugPrint('OPTIONAL HOLIDAY ERROR = $e');
      }
      return;
    } on DioException catch (e) {
      if (request != _request) return;
      errorMessage = _message(e.response?.data, 'Unable to load attendance');
    } catch (e) {
      if (request != _request) return;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('ATTENDANCE CALENDAR ERROR = $e');
    }

    if (request != _request) return;
    isLoading = false;
    notifyListeners();
  }

  Future<String?> toggleOptionalHoliday(OptionalHoliday holiday) async {
    if (holidayActionId != null) return 'Please wait';
    holidayActionId = holiday.id;
    notifyListeners();
    try {
      final response = holiday.selected
          ? await ApiService().deleteRequest(
              ApiConstants.holidaySelect(holiday.id),
              headers: _headers,
            )
          : await ApiService().postRequest(
              ApiConstants.holidaySelect(holiday.id),
              headers: _headers,
            );
      final code = response.statusCode ?? 0;
      final body = response.data;
      final failed =
          code < 200 ||
          code >= 300 ||
          (body is Map && body['success'] == false);
      if (failed) {
        return _message(body, 'Unable to update optional holiday');
      }
      await _reloadOptionalHolidays();
      return null;
    } on DioException catch (e) {
      return _message(e.response?.data, 'Unable to update optional holiday');
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      holidayActionId = null;
      notifyListeners();
    }
  }

  Future<String?> correctDay({
    required AttendanceCalendarDay day,
    required String employeeId,
    String? checkIn,
    String? checkOut,
    String? status,
    String? remarks,
    required String reason,
  }) async {
    final body = {
      'checkIn': checkIn == null || checkIn.isEmpty ? null : checkIn,
      'checkOut': checkOut == null || checkOut.isEmpty ? null : checkOut,
      'status': status == null || status.isEmpty ? null : status,
      'remarks': remarks == null || remarks.isEmpty ? null : remarks,
      'reason': reason,
    };
    final date = day.date.length >= 10 ? day.date.substring(0, 10) : day.date;
    try {
      final response = day.attendanceId != null && day.attendanceId!.isNotEmpty
          ? await ApiService().patchRequest(
              ApiConstants.attendanceById(day.attendanceId!),
              data: body,
              headers: _headers,
            )
          : await ApiService().postRequest(
              ApiConstants.attendanceManual,
              data: {...body, 'employeeId': employeeId, 'date': date},
              headers: _headers,
            );
      final code = response.statusCode ?? 0;
      final data = response.data;
      final ok =
          code >= 200 &&
          code < 300 &&
          (data is! Map || data['success'] != false);
      if (!ok) return _message(data, 'Unable to update attendance');

      final parsed = DateTime.tryParse(date);
      await load(
        year: parsed?.year ?? year,
        month: parsed?.month ?? month,
      );
      return null;
    } on DioException catch (e) {
      return _message(e.response?.data, 'Unable to update attendance');
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> _reloadOptionalHolidays() async {
    final holidayResponse = await ApiService().getRequest(
      ApiConstants.optionalHolidaysMine,
      queryParams: {'year': DateTime.now().year},
      headers: _headers,
    );
    if (holidayResponse.statusCode == 200 &&
        holidayResponse.data['success'] == true &&
        holidayResponse.data['data'] is Map) {
      optionalHolidays = OptionalHolidayMine.fromJson(
        Map<String, dynamic>.from(holidayResponse.data['data']),
      );
    }
  }
}

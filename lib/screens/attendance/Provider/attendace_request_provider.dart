import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/core/utills/file_download.dart';
import 'package:trackora/data/models/attendance_request_model.dart';

class AttendanceRequestProvider extends ChangeNotifier {
  static const int _pageSize = 20;

  bool isLoading = false;
  bool isSubmitting = false;
  String? cancellingId;
  String? errorMessage;
  String? submitError;
  String search = '';

  List<AttendanceRequest> _all = [];
  int _request = 0;

  static const int overtimePageSize = 20;
  List<AttendanceRequest> overtimeItems = [];
  int overtimePage = 1;
  int overtimeTotal = 0;
  bool overtimeLoading = false;
  bool overtimeLoadingMore = false;
  bool overtimeExporting = false;
  String? overtimeError;
  bool _overtimeLoaded = false;
  int _overtimeRequest = 0;
  String overtimeSearch = '';
  String overtimeStatus = '';
  String? overtimeFrom;
  String? overtimeTo;

  bool get overtimeHasFilters =>
      overtimeSearch.trim().isNotEmpty ||
      overtimeStatus.isNotEmpty ||
      overtimeFrom != null ||
      overtimeTo != null;

  Map<String, dynamic> get _overtimeQuery => {
    'scope': 'mine',
    'type': 'OVERTIME',
    if (overtimeSearch.trim().isNotEmpty) 'q': overtimeSearch.trim(),
    if (overtimeStatus.isNotEmpty) 'status': overtimeStatus,
    if (overtimeFrom != null) 'from': overtimeFrom,
    if (overtimeTo != null) 'to': overtimeTo,
  };

  bool get overtimeHasMore => overtimeItems.length < overtimeTotal;

  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token)}',
  };

  List<AttendanceRequest> get all => List.unmodifiable(_all);

  /// Reason se search
  List<AttendanceRequest> get items {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all.where((r) => r.reason.toLowerCase().contains(q)).toList();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  String _message(dynamic body, String fallback) {
    if (body is Map) {
      final error = body['error'];
      return body['message']?.toString() ??
          (error is Map ? error['message']?.toString() : error?.toString()) ??
          fallback;
    }
    return fallback;
  }

  Future<void> load() async {
    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = <AttendanceRequest>[];
      var page = 1;

      while (true) {
        final response = await ApiService().getRequest(
          '${ApiConstants.attendanceRequests}'
          '?scope=mine&page=$page&pageSize=$_pageSize',
          headers: _headers,
        );
        if (response.statusCode != 200 || response.data['success'] != true) {
          throw Exception(_message(response.data, 'Unable to load requests'));
        }

        final data = Map<String, dynamic>.from(response.data['data']);
        final list = data['items'] as List? ?? [];
        result.addAll(
          list.map(
            (e) => AttendanceRequest.fromJson(Map<String, dynamic>.from(e)),
          ),
        );

        final total = (data['total'] as num?)?.toInt() ?? 0;
        if (list.isEmpty || result.length >= total) break;
        page++;
      }

      if (request != _request) return;
      _all = result;
    } catch (e) {
      if (request != _request) return;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('REQUEST LIST ERROR = $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadOvertime({bool refresh = true}) async {
    if (!refresh &&
        (overtimeLoading || overtimeLoadingMore || !overtimeHasMore)) {
      return;
    }

    final page = refresh ? 1 : overtimePage + 1;
    final request = refresh ? ++_overtimeRequest : _overtimeRequest;
    if (refresh) {
      overtimeLoading = true;
      overtimeError = null;
    } else {
      overtimeLoadingMore = true;
    }
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.attendanceRequests,
        queryParams: {
          ..._overtimeQuery,
          'page': page,
          'pageSize': overtimePageSize,
        },
        headers: _headers,
      );
      if (response.statusCode != 200 || response.data['success'] != true) {
        throw Exception(
          _message(response.data, 'Unable to load overtime requests'),
        );
      }

      final data = Map<String, dynamic>.from(response.data['data']);
      final list = data['items'] as List? ?? [];
      final parsed = list
          .map((e) => AttendanceRequest.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (request != _overtimeRequest) return;
      overtimeTotal = (data['total'] as num?)?.toInt() ?? parsed.length;
      overtimePage = page;
      overtimeItems = refresh ? parsed : [...overtimeItems, ...parsed];
      _overtimeLoaded = true;
    } catch (e) {
      if (request != _overtimeRequest) return;
      overtimeError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('OVERTIME LIST ERROR = $e');
    }

    if (request != _overtimeRequest) return;
    overtimeLoading = false;
    overtimeLoadingMore = false;
    notifyListeners();
  }

  Future<void> setOvertimeFilters({
    String? search,
    String? status,
    String? from,
    String? to,
    bool clearFrom = false,
    bool clearTo = false,
    bool clearAll = false,
  }) {
    if (clearAll) {
      overtimeSearch = '';
      overtimeStatus = '';
      overtimeFrom = null;
      overtimeTo = null;
    } else {
      if (search != null) overtimeSearch = search;
      if (status != null) overtimeStatus = status;
      if (clearFrom) {
        overtimeFrom = null;
      } else if (from != null) {
        overtimeFrom = from;
      }
      if (clearTo) {
        overtimeTo = null;
      } else if (to != null) {
        overtimeTo = to;
      }
    }
    return loadOvertime();
  }

  Future<String?> exportOvertime() async {
    if (overtimeExporting) return null;
    overtimeExporting = true;
    notifyListeners();
    try {
      await downloadApiFile(
        endpoint: ApiConstants.attendanceRequests,
        fileName: 'overtime-requests.xlsx',
        queryParams: {..._overtimeQuery, 'format': 'xlsx'},
        expectXlsx: true,
      );
      return 'Excel file downloaded';
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      overtimeExporting = false;
      notifyListeners();
    }
  }

  /// date: yyyy-MM-dd, time: HH:mm (24 hour)
  Future<bool> submit({
    required String type,
    required String date,
    String? fromTime,
    String? toTime,
    required String reason,
  }) async {
    if (isSubmitting) return false;
    isSubmitting = true;
    submitError = null;
    notifyListeners();

    var success = false;
    try {
      // Agar ApiService me POST method ka naam alag hai to yahi line badlo
      final response = await ApiService().postRequest(
        ApiConstants.attendanceRequests,
        data: {
          'type': type,
          'date': date,
          if (fromTime != null) 'fromTime': fromTime,
          if (toTime != null) 'toTime': toTime,
          'reason': reason,
        },
        headers: _headers,
      );

      final code = response.statusCode;
      success =
          (code == 200 || code == 201) && response.data['success'] == true;
      if (!success) {
        submitError = _message(response.data, 'Unable to send request');
      }
    } on DioException catch (e) {
      submitError = _message(e.response?.data, 'Unable to send request');
    } catch (e) {
      submitError = 'Unable to send request';
      debugPrint('REQUEST SUBMIT ERROR = $e');
    }

    isSubmitting = false;
    notifyListeners();
    if (success) {
      await load();
      if (_overtimeLoaded || type == 'OVERTIME') {
        await loadOvertime();
      }
    }
    return success;
  }

  Future<String?> cancel(String id) async {
    if (cancellingId != null) return 'Please wait';
    cancellingId = id;
    notifyListeners();

    try {
      final response = await ApiService().postRequest(
        ApiConstants.attendanceRequestCancel(id),
        headers: _headers,
      );
      final body = response.data;
      debugPrint('REQUEST CANCEL STATUS: ${response.statusCode}');
      debugPrint('REQUEST CANCEL BODY: $body');

      final ok =
          (response.statusCode == 200 || response.statusCode == 201) &&
          body is Map &&
          body['success'] == true;
      if (!ok) {
        return _message(body, 'Unable to cancel request');
      }

      final data = body['data'];
      if (data is Map) {
        final updated = AttendanceRequest.fromJson(
          Map<String, dynamic>.from(data),
        );
        _all = [for (final item in _all) item.id == id ? updated : item];
      } else {
        _all = [
          for (final item in _all)
            item.id == id ? item.copyWith(status: 'CANCELLED') : item,
        ];
      }
      notifyListeners();
      await load();
      if (_overtimeLoaded) await loadOvertime();
      return null;
    } on DioException catch (e) {
      return _message(e.response?.data, 'Unable to cancel request');
    } catch (e) {
      debugPrint('REQUEST CANCEL ERROR = $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      cancellingId = null;
      notifyListeners();
    }
  }
}

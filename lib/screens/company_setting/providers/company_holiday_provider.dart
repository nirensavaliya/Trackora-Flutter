import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/company_holiday_model.dart';

enum HolidayType {
  all('All types'),
  fixed('Fixed only'),
  optional('Optional only');

  const HolidayType(this.label);
  final String label;
}

class CompanyHolidayProvider extends ChangeNotifier {
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';
  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  static const int _pageSize = 20;

  List<CompanyHoliday> _items = [];
  List<HolidayBranch> branches = [];
  bool isLoading = false;
  String? error;
  bool _reloadAgain = false;

  // ───────────── Filters ─────────────

  int year = DateTime.now().year;
  String query = '';
  String? filterBranchId; // null = All branches
  HolidayType type = HolidayType.all;

  /// Branch chunne par us branch ke aur "All branches" wale holidays dikhte hain.
  List<CompanyHoliday> get items {
    final q = query.trim().toLowerCase();
    return _items.where((h) {
      if (q.isNotEmpty && !h.name.toLowerCase().contains(q)) return false;
      if (filterBranchId != null &&
          h.branchId != null &&
          h.branchId != filterBranchId) {
        return false;
      }
      return switch (type) {
        HolidayType.all => true,
        HolidayType.fixed => !h.isOptional,
        HolidayType.optional => h.isOptional,
      };
    }).toList();
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void setFilterBranch(String? value) {
    filterBranchId = value;
    notifyListeners();
  }

  void setType(HolidayType value) {
    type = value;
    notifyListeners();
  }

  void setYear(int value) {
    if (year == value) return;
    year = value;
    _items = [];
    load();
  }

  void resetFilters() {
    year = DateTime.now().year;
    query = '';
    filterBranchId = null;
    type = HolidayType.all;
    _items = [];
    notifyListeners();
  }

  // ───────────── Add / Edit form ─────────────

  final nameController = TextEditingController();
  DateTime? formDate;
  String? formBranchId; // null = All branches
  String? formBranchName;
  bool isOptional = false;
  bool isSaving = false;
  String? _editingId;

  /// Dialog kholne se pehle call karein. [holiday] null ho to naya form.
  void initForm([CompanyHoliday? holiday]) {
    _editingId = holiday?.id;
    nameController.text = holiday?.name ?? '';
    formDate = holiday == null ? null : DateTime.tryParse(holiday.date);
    formBranchId = holiday?.branchId;
    formBranchName = holiday?.branchName;
    isOptional = holiday?.isOptional ?? false;
    isSaving = false;
  }

  void setDate(DateTime value) {
    formDate = value;
    notifyListeners();
  }

  void setFormBranch(String? value) {
    formBranchId = value;
    notifyListeners();
  }

  void setOptional(bool value) {
    isOptional = value;
    notifyListeners();
  }

  String apiDate(DateTime d) =>
      '${d.year}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // ───────────── API ─────────────

  Future<void> loadBranches() async {
    try {
      final data = _data(
        await ApiService().getRequest(ApiConstants.branches, headers: _headers),
      );
      branches = (data as List)
          .map(
            (e) => HolidayBranch.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('BRANCH ERROR = $e');
    }
  }

  Future<void> load() async {
    if (isLoading) {
      _reloadAgain = true;
      return;
    }
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      do {
        _reloadAgain = false;
        final requestedYear = year;
        final all = <CompanyHoliday>[];
        var page = 1;
        while (true) {
          final data =
              _data(
                    await ApiService().getRequest(
                      '${ApiConstants.holidays}'
                      '?year=$requestedYear&page=$page&pageSize=$_pageSize',
                      headers: _headers,
                    ),
                  )
                  as Map;
          final list = (data['items'] as List? ?? [])
              .map(
                (e) => CompanyHoliday.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();
          all.addAll(list);

          final total = (data['total'] as num?)?.toInt() ?? all.length;
          if (list.isEmpty || all.length >= total) break;
          page++;
        }
        _items = all..sort((a, b) => a.date.compareTo(b.date));
      } while (_reloadAgain);
    } catch (e) {
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  /// Success par null, fail par error message.
  Future<String?> save() async {
    final date = formDate;
    if (date == null) return 'Select a date';

    isSaving = true;
    notifyListeners();

    try {
      // branchId null bhi bhejna zaroori hai, wahi "All branches" hai.
      final body = {
        'date': apiDate(date),
        'name': nameController.text.trim(),
        'branchId': formBranchId,
        'isOptional': isOptional,
      };
      debugPrint('HOLIDAY BODY = $body');

      final response = _editingId == null
          ? await ApiService().postRequest(
              ApiConstants.holidays,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.holidays}/$_editingId',
              data: body,
              headers: _headers,
            );
      _data(response);

      // Saved holiday jis saal ka hai, list usi saal par le aate hain.
      year = date.year;
      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> delete(CompanyHoliday holiday) async {
    try {
      _data(
        await ApiService().deleteRequest(
          '${ApiConstants.holidays}/${holiday.id}',
          headers: _headers,
        ),
      );
      _items = _items.where((e) => e.id != holiday.id).toList();
      notifyListeners();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  /// Response check karke `data` deta hai (Map ya List).
  dynamic _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    final failed = body is Map && body['success'] == false;

    if (code < 200 || code >= 300 || failed) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }
    return body is Map ? body['data'] : null;
  }

  String? _serverMessage(dynamic body) {
    if (body is! Map) return null;
    final error = body['error'];
    final message =
        body['message'] ?? (error is Map ? error['message'] : error);
    return message?.toString();
  }

  String _message(Object e) {
    if (e is _ApiException) return e.message;
    debugPrint('HOLIDAY ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);

  final String message;
}

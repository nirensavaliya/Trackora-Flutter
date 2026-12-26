import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../../core/constants/api_service.dart';
import '../../../core/storage/local_storage.dart';
import '../../../data/models/expense_category_model.dart';
import '../../../data/models/expense_model.dart';

// State for one tab, so the two lists never overwrite each other.
class ClaimsState {
  List<ExpenseModel> items = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  bool isFetching = false;
  bool loaded = false;
  bool hasMore = false;
  String? error;
  String? moreError;
  int page = 0;
  int received = 0;
  int requestId = 0;
}

class ExpenseProvider extends ChangeNotifier {
  static const String _myScope = 'mine';
  static const String _teamScope = 'team';
  static const int _pageSize = 20;

  // So that no button can stay on "Submitting..." forever.
  static const Duration _timeout = Duration(seconds: 20);
  static const Duration _uploadTimeout = Duration(seconds: 60);
  static const String _timeoutMessage =
      'Server is taking too long. Check the list before trying again.';

  final ApiService _api = ApiService();

  final ClaimsState mine = ClaimsState();
  final ClaimsState team = ClaimsState();

  bool _disposed = false;
  int _categoryRequestId = 0;

  // Same token header as HelpdeskProvider.
  String get _token =>
      GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

  Map<String, String> get _authHeader {
    final token = _token;
    return token.isEmpty ? {} : {'Authorization': 'Bearer $token'};
  }

  List<ExpenseModel> get myClaims => mine.items;
  List<ExpenseModel> get allClaims => team.items;

  List<ExpenseCategoryModel> categories = [];
  bool isCategoryLoading = false;
  String? categoryError;
  String? categoryActionError;
  String? claimActionError;
  bool isExporting = false;
  final Set<String> cancellingIds = {};
  final Set<String> cancelledIds = {};

  // Status to show on screen. Changes as soon as Cancel is tapped.
  String statusOf(ExpenseModel claim) =>
      cancelledIds.contains(claim.id) ? 'Cancelled' : claim.status;

  // Loads page 1.
  Future<void> getClaims({required bool mine}) => _getClaims(mine, page: 1);

  // Backward compatibility for existing screen calls.
  Future<void> fetchClaims({required bool mine}) => getClaims(mine: mine);

  // Loads the next page and appends it.
  Future<void> loadMore({required bool mine}) async {
    final state = mine ? this.mine : team;

    if (state.isFetching || state.isLoadingMore || !state.hasMore) {
      return;
    }

    await _getClaims(mine, page: state.page + 1);
  }

  Future<void> _getClaims(bool isMine, {required int page}) async {
    final state = isMine ? mine : team;
    final isFirst = page == 1;
    final requestId = ++state.requestId;

    state.isFetching = true;
    // Show the loader only the first time. Later refreshes are silent.
    state.isLoading = isFirst && !state.loaded;
    state.isLoadingMore = !isFirst;

    if (isFirst) state.error = null;
    state.moreError = null;

    _notify();

    try {
      final response = await _api
          .getRequest(
            ApiConstants.expenses,
            queryParams: {
              'scope': isMine ? _myScope : _teamScope,
              'page': page,
              'pageSize': _pageSize,
            },
            headers: _authHeader,
          )
          .timeout(_timeout);

      final body = response.data;

      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map ? body['message'] ?? 'API Error' : 'Invalid response',
        );
      }

      // data can be a List or a paginated Map.
      final data = body['data'];

      final List raw = data is List
          ? data
          : (data is Map ? data['items'] as List? ?? [] : []);

      final claims = raw
          .whereType<Map>()
          .map((e) => ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      if (requestId != state.requestId) return;

      state.items = isFirst ? claims : [...state.items, ...claims];
      state.loaded = true;

      state.page = page;
      state.received = (isFirst ? 0 : state.received) + raw.length;

      final total = data is Map ? data['total'] as num? : null;

      state.hasMore =
          data is Map &&
          raw.isNotEmpty &&
          (total != null ? state.received < total : raw.length >= _pageSize);
    } catch (e) {
      if (requestId != state.requestId) return;

      final message = _errorMessage(e, action: 'view');

      if (isFirst) {
        state.error = message;
      } else {
        state.moreError = message;
      }

      debugPrint('EXPENSES ERROR: $e');
    }

    state.isFetching = false;
    state.isLoading = false;
    state.isLoadingMore = false;

    _notify();
  }

  Future<void> fetchCategories({
    bool showError = true,
    bool force = false,
  }) async {
    if (isCategoryLoading && !force) return;

    final requestId = ++_categoryRequestId;
    isCategoryLoading = true;
    categoryError = null;
    _notify();

    try {
      final response = await _api
          .getRequest(
            ApiConstants.expenseCategories,
            queryParams: {'all': 1},
            headers: _authHeader,
          )
          .timeout(_timeout);

      final body = response.data;

      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map ? body['message'] ?? 'API Error' : 'Invalid response',
        );
      }

      final data = body['data'];
      final List raw = data is List
          ? data
          : (data is Map ? data['items'] as List? ?? [] : []);

      if (requestId != _categoryRequestId) return;

      categories = raw
          .whereType<Map>()
          .map(
            (e) => ExpenseCategoryModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } catch (e) {
      if (showError && requestId == _categoryRequestId) {
        categoryError = _errorMessage(e, action: 'view');
      }

      debugPrint('EXPENSE CATEGORIES ERROR: $e');
    } finally {
      if (requestId == _categoryRequestId) {
        isCategoryLoading = false;
        _notify();
      }
    }
  }

  // Puts the saved category in the list at once, if the API returns it.
  void _applyCategory(dynamic body) {
    final data = body is Map ? body['data'] : null;
    if (data is! Map ||
        (data['id'] ?? data['_id']) == null ||
        data['name'] == null) {
      return;
    }

    try {
      final saved = ExpenseCategoryModel.fromJson(
        Map<String, dynamic>.from(data),
      );
      final index = categories.indexWhere((c) => c.id == saved.id);

      if (index < 0) {
        categories = [...categories, saved];
      } else {
        categories = [...categories]..[index] = saved;
      }
      _notify();
    } catch (e) {
      debugPrint('APPLY CATEGORY ERROR: $e');
    }
  }

  Future<bool> addCategory({
    required String name,
    double? monthlyLimit,
    required bool needsReceipt,
    bool isActive = true,
  }) async {
    categoryActionError = null;

    try {
      final Map<String, dynamic> data = {
        'name': name.trim(),
        'needsReceipt': needsReceipt,
        'isActive': isActive,
      };

      if (monthlyLimit != null) {
        data['monthlyLimit'] = monthlyLimit;
      }

      debugPrint('ADD CATEGORY REQUEST: $data');

      final response = await _api
          .postRequest(
            ApiConstants.expenseCategories,
            data: data,
            headers: _authHeader,
          )
          .timeout(_timeout);

      debugPrint('ADD CATEGORY STATUS: ${response.statusCode}');
      debugPrint('ADD CATEGORY RESPONSE: ${response.data}');

      final body = response.data;

      final isSuccess =
          response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          !(body is Map && body['success'] == false);

      if (!isSuccess) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to add category'
              : 'Failed to add category',
        );
      }

      _applyCategory(body);

      // Refresh in the background so the dialog closes right away.
      fetchCategories(showError: false, force: true);

      return true;
    } catch (e) {
      debugPrint('ADD CATEGORY ERROR: $e');

      categoryActionError = e is TimeoutException
          ? _timeoutMessage
          : e.toString().replaceFirst('Exception: ', '');

      return false;
    }
  }

  Future<bool> updateCategory({
    required String id,
    required String name,
    double? monthlyLimit,
    required bool needsReceipt,
    required bool isActive,
  }) async {
    categoryActionError = null;

    try {
      final Map<String, dynamic> data = {
        'name': name.trim(),
        'needsReceipt': needsReceipt,
        'isActive': isActive,
      };

      if (monthlyLimit != null) {
        data['monthlyLimit'] = monthlyLimit;
      }

      debugPrint('UPDATE CATEGORY ID: $id');
      debugPrint('UPDATE CATEGORY REQUEST: $data');

      final response = await _api
          .patchRequest(
            '${ApiConstants.expenseCategories}/$id',
            data: data,
            headers: _authHeader,
          )
          .timeout(_timeout);

      debugPrint('UPDATE CATEGORY STATUS: ${response.statusCode}');
      debugPrint('UPDATE CATEGORY RESPONSE: ${response.data}');

      final body = response.data;

      final isSuccess =
          response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          !(body is Map && body['success'] == false);

      if (!isSuccess) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to update category'
              : 'Failed to update category',
        );
      }

      _applyCategory(body);

      // Refresh in the background so the dialog closes right away.
      fetchCategories(showError: false, force: true);

      return true;
    } catch (e) {
      debugPrint('UPDATE CATEGORY ERROR: $e');

      categoryActionError = e is TimeoutException
          ? _timeoutMessage
          : e.toString().replaceFirst('Exception: ', '');

      return false;
    }
  }

  Future<bool> addClaim({
    required String categoryId,
    required DateTime date,
    required double amount,
    required String description,
    PlatformFile? bill,
  }) async {
    claimActionError = null;

    try {
      // Upload the bill and read the profile at the same time.
      final results = await Future.wait<dynamic>([
        bill != null
            ? _uploadBill(bill)
            : Future<Map<String, dynamic>?>.value(),
        _myEmployeeId(),
      ]);

      final receipt = results[0] as Map<String, dynamic>?;
      final employeeId = results[1] as String?;

      final receipts = <Map<String, dynamic>>[if (receipt != null) receipt];

      final data = <String, dynamic>{
        if (employeeId != null) 'employeeId': employeeId,
        'categoryId': categoryId,
        'date':
            '${date.year}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
        'amount': amount,
        'description': description.trim(),
        'receipts': receipts,
      };

      debugPrint('ADD CLAIM REQUEST: $data');

      final response = await _api
          .postRequest(ApiConstants.expenses, data: data, headers: _authHeader)
          .timeout(_timeout);

      debugPrint('ADD CLAIM RESPONSE: ${response.statusCode} ${response.data}');

      final body = response.data;
      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to add claim'
              : 'Invalid response',
        );
      }

      _addLocalClaim(body);

      // Refresh in the background so the dialog closes right away.
      getClaims(mine: true);
      return true;
    } catch (e) {
      debugPrint('ADD CLAIM ERROR: $e');
      claimActionError = _errorMessage(e);
      // The server may have saved it even though the reply was late.
      if (e is TimeoutException) getClaims(mine: true);
      return false;
    }
  }

  // Shows the new claim at once, if the API returns it.
  void _addLocalClaim(dynamic body) {
    final data = body is Map ? body['data'] : null;
    if (data is! Map || (data['id'] ?? data['_id']) == null) return;

    try {
      final claim = ExpenseModel.fromJson(Map<String, dynamic>.from(data));
      if (claim.category.isEmpty || mine.items.any((c) => c.id == claim.id)) {
        return;
      }
      mine.items = [claim, ...mine.items];
      _notify();
    } catch (e) {
      debugPrint('ADD LOCAL CLAIM ERROR: $e');
    }
  }

  Future<bool> cancelClaim(String id) async {
    if (id.isEmpty || cancellingIds.contains(id)) return false;

    claimActionError = null;
    cancellingIds.add(id);
    cancelledIds.add(id); // Hide the Cancel button immediately.
    _notify();

    try {
      final response = await _api
          .postRequest(
            '${ApiConstants.expenses}/$id/cancel',
            data: <String, dynamic>{},
            headers: _authHeader,
          )
          .timeout(_timeout);

      final body = response.data;
      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to cancel claim'
              : 'Invalid response',
        );
      }

      getClaims(mine: true);
      return true;
    } catch (e) {
      debugPrint('CANCEL CLAIM ERROR: $e');
      cancelledIds.remove(id); // Failed, so bring the old status back.
      claimActionError = _errorMessage(e, action: 'cancel');
      if (e is TimeoutException) getClaims(mine: true);
      return false;
    } finally {
      cancellingIds.remove(id);
      _notify();
    }
  }

  DioMediaType _mediaType(String fileName) {
    switch (fileName.split('.').last.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return DioMediaType('image', 'jpeg');
      case 'png':
        return DioMediaType('image', 'png');
      case 'pdf':
        return DioMediaType('application', 'pdf');
      default:
        return DioMediaType('application', 'octet-stream');
    }
  }

  Future<Map<String, dynamic>> _uploadBill(PlatformFile file) async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        await file.readAsBytes(),
        filename: file.name,
        contentType: _mediaType(file.name),
      ),
    });

    final response = await _api
        .postRequest(
          ApiConstants.expenseReceipts,
          data: form,
          headers: _authHeader,
        )
        .timeout(_uploadTimeout);

    debugPrint('RECEIPT RESPONSE: ${response.statusCode} ${response.data}');

    final body = response.data;
    if (body is! Map || body['success'] != true) {
      throw Exception(
        body is Map
            ? body['message'] ?? 'Bill upload failed'
            : 'Bill upload failed',
      );
    }

    final data = body['data'];
    final key = data is Map ? data['key']?.toString() : data?.toString();

    if (key == null || key.isEmpty) {
      throw Exception('Bill uploaded, but no key was returned');
    }

    return {'key': key, 'name': file.name};
  }

  // Returns the message to show, or null if there is nothing to show.
  Future<String?> exportClaims({required bool mine}) async {
    if (isExporting) return null;
    isExporting = true;
    _notify();

    try {
      // ResponseType.bytes is required, otherwise the xlsx file gets corrupted.
      final dio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseurl,
          connectTimeout: _timeout,
          receiveTimeout: _uploadTimeout,
        ),
      );

      final response = await dio.get<List<int>>(
        ApiConstants.expenses,
        queryParameters: {
          'scope': mine ? _myScope : _teamScope,
          'format': 'xlsx',
        },
        options: Options(
          responseType: ResponseType.bytes,
          headers: _authHeader,
        ),
      );

      final bytes = Uint8List.fromList(response.data ?? const []);

      // Every xlsx file starts with "PK". Anything else is not an Excel file.
      if (bytes.length < 2 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
        throw Exception('Server did not return an Excel file');
      }

      if (_disposed) return null;

      final now = DateTime.now();
      final date =
          '${now.year}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final name = mine ? 'my_claims' : 'all_claims';

      final saved = await FilePicker.saveFile(
        dialogTitle: 'Save Excel file',
        fileName: '${name}_$date.xlsx',
        bytes: bytes,
      );

      // On web the browser downloads the file and no path is returned.
      return saved != null || kIsWeb ? 'Excel file exported' : null;
    } on DioException catch (e) {
      debugPrint('EXPORT ERROR: $e');
      return _exportErrorMessage(e);
    } catch (e) {
      debugPrint('EXPORT ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isExporting = false;
      _notify();
    }
  }

  // The error body also arrives as bytes, so decode it first.
  String _exportErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is List<int>) {
      try {
        final body = jsonDecode(utf8.decode(data));
        if (body is Map && body['message'] != null) {
          return body['message'].toString();
        }
      } catch (_) {}
    }

    switch (e.response?.statusCode) {
      case 401:
        return 'Session expired. Please log in again.';
      case 403:
        return 'You are not allowed to export these claims';
      default:
        return 'Export failed. Please try again.';
    }
  }

  Future<String?> _myEmployeeId() async {
    final response = await _api
        .getRequest(ApiConstants.myProfile, headers: _authHeader)
        .timeout(_timeout);
    debugPrint('MY PROFILE: ${response.data}');

    final body = response.data;
    final data = body is Map ? body['data'] : null;
    if (data is! Map) return null;

    final employee = data['employee'];
    return (data['employeeId'] ?? (employee is Map ? employee['id'] : null))
        ?.toString();
  }

  String _errorMessage(Object e, {String action = 'add'}) {
    if (e is TimeoutException) return _timeoutMessage;
    if (e is DioException) {
      final body = e.response?.data;
      if (body is Map && body['message'] != null) {
        return body['message'].toString();
      }
      if (e.response?.statusCode == 403) {
        return 'You are not allowed to $action this claim';
      }
      return 'Request failed. Please try again.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

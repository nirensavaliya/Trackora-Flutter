import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../../core/constants/api_service.dart';
import '../../../core/storage/local_storage.dart';
import '../../../data/models/expense_advance_model.dart';
import '../../../data/models/expense_category_model.dart';
import '../../../data/models/expense_item_model.dart';
import '../../../data/models/expense_model.dart';

// Lets the screen use ExpenseItemModel through the provider import.
export '../../../data/models/expense_item_model.dart';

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
  // CONSTANTS
  static const String _myScope = 'mine';
  static const int _pageSize = 20;

  // So that no button can stay on "Submitting..." forever.
  static const Duration _timeout = Duration(seconds: 20);
  static const Duration _uploadTimeout = Duration(seconds: 60);

  static const String _timeoutMessage =
      'Server is taking too long. Check the list before trying again.';

  // INITIALIZATION AND API
  final ApiService _api = ApiService();

  final ClaimsState mine = ClaimsState();
  final ClaimsState team = ClaimsState();
  // MY ADVANCES ONLY
  final ClaimsState myAdvancesState = ClaimsState();

  List<ExpenseAdvanceModel> myAdvances = [];

  String? advanceError;
  bool isRequestingAdvance = false;
  String? advanceRequestError;
  final Set<String> cancellingAdvanceIds = {};

  bool _disposed = false;

  // Token
  // Same token header as HelpdeskProvider.
  String get _token =>
      GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

  Map<String, String> get _authHeader {
    final token = _token;
    return token.isEmpty ? {} : {'Authorization': 'Bearer $token'};
  }

  // GETTERS AND LOCAL STATE
  List<ExpenseModel> get myClaims => mine.items;
  List<ExpenseModel> get allClaims => team.items;

  // Claim numbers (EXP-0016) for the "Expense claims" rows, by claim id.
  final Map<String, String> _claimNumbers = {};

  String claimNumberOf(ExpenseModel claim) => _claimNumbers[claim.id] ?? '';

  // Raw "My expenses" rows by item id, for fields the model doesn't keep.
  final Map<String, Map<String, dynamic>> _itemJson = {};

  String itemText(String itemId, String key) =>
      _itemJson[itemId]?[key]?.toString() ?? '';

  // Used only by the category dropdown in the new claim dialog.
  List<ExpenseCategoryModel> categories = [];

  bool _isFetchingCategories = false;

  String? claimActionError;
  bool isExporting = false;

  final Set<String> cancellingIds = {};
  final Set<String> cancelledIds = {};
  final Set<String> deletingIds = {};

  bool isClaiming = false;

  // Status to show on screen. Changes as soon as Cancel is tapped.
  String statusOf(ExpenseModel claim) =>
      cancelledIds.contains(claim.id) ? 'Cancelled' : claim.status;

  // MY EXPENSES API (GET)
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
            isMine ? ApiConstants.expenseItems : ApiConstants.expenses,
            queryParams: {
              if (!isMine) 'scope': _myScope,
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

      final List<ExpenseModel> claims = raw.whereType<Map>().map((e) {
        final json = Map<String, dynamic>.from(e);

        if (isMine) {
          final item = ExpenseItemModel.fromJson(json);
          _itemJson[item.itemId] = json;
          return item;
        }

        final claim = ExpenseModel.fromJson(json);

        _claimNumbers[claim.id] =
            (json['claimNumber'] ?? json['claimNo'] ?? json['number'] ?? '')
                .toString();

        return claim;
      }).toList();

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

  // EMPLOYEE PROFILE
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

  // EXPENSE ITEM API
  // POST /expenses/items.
  // Edit (id given): PATCH /expenses/items/{id}.
  // Returns the item id ('' if the server sent none), or null on failure.
  Future<String?> saveExpense({
    String? id,
    required String categoryId,
    required String title,
    required DateTime date,
    required double amount,
    String costCenter = '',
    String billNumber = '',
    String merchant = '',
    String remark = '',
    List<ExpenseReceipt> keptReceipts = const [],
    PlatformFile? bill,
  }) async {
    claimActionError = null;

    try {
      final receipt = bill == null ? null : await _uploadBill(bill);

      String two(int n) => n.toString().padLeft(2, '0');

      final data = <String, dynamic>{
        'categoryId': categoryId,
        'title': title.trim(),
        'date': '${date.year}-${two(date.month)}-${two(date.day)}',
        'amount': amount,
        'receipts': [
          // The model keeps the storage key in "url".
          for (final r in keptReceipts) {'key': r.url, 'name': r.name},
          if (receipt != null) receipt,
        ],
      };

      // Empty text is sent only when editing clears an existing value.
      void addText(String key, String value) {
        final had = id != null && itemText(id, key).isNotEmpty;

        if (value.trim().isNotEmpty || had) {
          data[key] = value.trim();
        }
      }

      addText('costCenter', costCenter);
      addText('billNumber', billNumber);
      addText('merchant', merchant);
      addText('remark', remark);

      // Not on the form, so keep whatever the expense already has.
      if (id != null) {
        addText('travelMode', itemText(id, 'travelMode'));
      }

      final Object? body;

      if (id == null) {
        final response = await _api
            .postRequest(
              ApiConstants.expenseItems,
              data: data,
              headers: _authHeader,
            )
            .timeout(_timeout);

        body = response.data;
      } else {
        final response = await Dio(BaseOptions(baseUrl: ApiConstants.baseurl))
            .patch(
              ApiConstants.expenseItemById(id),
              data: data,
              options: Options(headers: _authHeader),
            )
            .timeout(_timeout);

        body = response.data;
      }

      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to save expense'
              : 'Invalid response',
        );
      }

      getClaims(mine: true); // Refresh "My expenses".

      final saved = body['data'];

      return id ?? (saved is Map ? saved['id']?.toString() ?? '' : '');
    } catch (e) {
      debugPrint('SAVE EXPENSE ERROR: $e');

      claimActionError = _errorMessage(e, action: 'save');

      // The server may have saved it even though the reply was late.
      if (e is TimeoutException) getClaims(mine: true);

      return null;
    }
  }

  // POST /expenses/items/claim { itemIds: [...] }
  Future<bool> claimExpenses(List<String> itemIds) async {
    if (itemIds.isEmpty || isClaiming) return false;

    claimActionError = null;
    isClaiming = true;

    _notify();

    void refresh() {
      getClaims(mine: true);
      if (team.loaded) getClaims(mine: false);
    }

    try {
      final response = await _api
          .postRequest(
            ApiConstants.expenseItemsClaim,
            data: <String, dynamic>{'itemIds': itemIds},
            headers: _authHeader,
          )
          .timeout(_timeout);

      final body = response.data;

      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to claim expenses'
              : 'Invalid response',
        );
      }

      refresh();
      return true;
    } catch (e) {
      debugPrint('CLAIM EXPENSES ERROR: $e');

      claimActionError = _errorMessage(e, action: 'submit');

      if (e is TimeoutException) refresh();

      return false;
    } finally {
      isClaiming = false;
      _notify();
    }
  }

  // DELETE /expenses/items/{id}
  Future<bool> deleteExpense(String id) async {
    if (id.isEmpty || deletingIds.contains(id)) return false;

    claimActionError = null;
    deletingIds.add(id);

    _notify();

    try {
      final response = await Dio(BaseOptions(baseUrl: ApiConstants.baseurl))
          .delete(
            ApiConstants.expenseItemById(id),
            options: Options(headers: _authHeader),
          )
          .timeout(_timeout);

      final body = response.data;

      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to delete expense'
              : 'Invalid response',
        );
      }

      getClaims(mine: true);
      return true;
    } catch (e) {
      debugPrint('DELETE EXPENSE ERROR: $e');

      claimActionError = _errorMessage(e, action: 'delete');

      if (e is TimeoutException) getClaims(mine: true);

      return false;
    } finally {
      deletingIds.remove(id);
      _notify();
    }
  }

  // CATEGORIES API (GET)
  // Loads the categories for the new claim dropdown.
  Future<void> fetchCategories() async {
    if (_isFetchingCategories) return;

    _isFetchingCategories = true;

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

      categories = raw
          .whereType<Map>()
          .map(
            (e) => ExpenseCategoryModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();

      _notify();
    } catch (e) {
      debugPrint('EXPENSE CATEGORIES ERROR: $e');
    } finally {
      _isFetchingCategories = false;
    }
  }

  //EXPENSE CLAIM API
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

      // Refresh in the background so the dialog closes right away.
      getClaims(mine: true);
      if (team.loaded) getClaims(mine: false);

      return true;
    } catch (e) {
      debugPrint('ADD CLAIM ERROR: $e');

      claimActionError = _errorMessage(e);

      // The server may have saved it even though the reply was late.
      if (e is TimeoutException) {
        getClaims(mine: true);
        if (team.loaded) getClaims(mine: false);
      }

      return false;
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
      if (team.loaded) getClaims(mine: false);

      return true;
    } catch (e) {
      debugPrint('CANCEL CLAIM ERROR: $e');

      cancelledIds.remove(id); // Failed, so bring the old status back.

      claimActionError = _errorMessage(e, action: 'cancel');

      if (e is TimeoutException) {
        getClaims(mine: true);
        if (team.loaded) getClaims(mine: false);
      }

      return false;
    } finally {
      cancellingIds.remove(id);
      _notify();
    }
  }

  // RECEIPT UPLOAD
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

  // EXPORT EXPENSES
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
        queryParameters: {'scope': _myScope, 'format': 'xlsx'},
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

      String two(int n) => n.toString().padLeft(2, '0');

      // The time keeps the name unique, so older exports aren't overwritten.
      final stamp =
          '${now.year}-${two(now.month)}-${two(now.day)}_'
          '${two(now.hour)}${two(now.minute)}${two(now.second)}';

      final fileName = '${mine ? 'my_expenses' : 'expense_claims'}_$stamp.xlsx';

      return await _saveExcel(fileName, bytes);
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

  Future<Directory?> _defaultDownloadDir() async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // Public Downloads folder.
        return Directory('/storage/emulated/0/Download');

      case TargetPlatform.iOS:
        // iOS has no shared Downloads folder.
        return getApplicationDocumentsDirectory();

      default:
        return getDownloadsDirectory();
    }
  }

  Future<String?> _saveExcel(String fileName, Uint8List bytes) async {
    // On web the browser decides where the file goes.
    if (!kIsWeb) {
      try {
        // Android: save through MediaStore so it shows in the file manager.
        if (defaultTargetPlatform == TargetPlatform.android) {
          await const MethodChannel(
            'trackora/downloads',
          ).invokeMethod('save', {'name': fileName, 'bytes': bytes});

          return 'Saved to Downloads: $fileName';
        }

        final dir = await _defaultDownloadDir();

        if (dir != null) {
          await File('${dir.path}/$fileName').writeAsBytes(bytes, flush: true);

          final folder = defaultTargetPlatform == TargetPlatform.iOS
              ? 'app documents'
              : 'Downloads';

          return 'Saved to $folder: $fileName';
        }
      } catch (e) {
        debugPrint('DEFAULT SAVE ERROR: $e');
      }
    }

    // Fallback: let the user pick the location.
    final saved = await FilePicker.saveFile(
      dialogTitle: 'Save Excel file',
      fileName: fileName,
      bytes: bytes,
    );

    return saved != null || kIsWeb ? 'Excel file exported' : null;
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

  // COMMON ERROR HANDLING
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

  Future<void> fetchMyAdvances({String? status, bool refresh = false}) async {
    final state = myAdvancesState;

    if (state.isFetching) return;

    final page = refresh ? 1 : state.page + 1;

    if (!refresh && state.loaded && !state.hasMore) return;

    final requestId = ++state.requestId;

    state.isFetching = true;
    state.isLoading = page == 1 && !state.loaded;
    state.isLoadingMore = page > 1;
    state.error = null;
    advanceError = null;

    _notify();

    try {
      final response = await _api
          .getRequest(
            ApiConstants.expenseAdvances,
            queryParams: {
              'scope': 'mine',
              if (status != null && status.isNotEmpty) 'status': status,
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

      final data = body['data'];

      final List raw = data is List
          ? data
          : (data is Map ? data['items'] as List? ?? [] : []);

      final advances = raw
          .whereType<Map>()
          .map(
            (e) => ExpenseAdvanceModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();

      if (requestId != state.requestId) return;

      myAdvances = page == 1 ? advances : [...myAdvances, ...advances];

      state.loaded = true;
      state.page = page;
      state.received = (page == 1 ? 0 : state.received) + raw.length;

      final total = data is Map ? data['total'] as num? : null;

      state.hasMore =
          data is Map &&
          raw.isNotEmpty &&
          (total != null ? state.received < total : raw.length >= _pageSize);
    } catch (e) {
      if (requestId != state.requestId) return;

      advanceError = _errorMessage(e, action: 'view');
      state.error = advanceError;

      debugPrint('MY ADVANCES ERROR: $e');
    } finally {
      if (requestId == state.requestId) {
        state.isFetching = false;
        state.isLoading = false;
        state.isLoadingMore = false;
        _notify();
      }
    }
  }

  Future<bool> requestAdvance({
    required double amount,
    required String purpose,
  }) async {
    if (isRequestingAdvance) return false;

    isRequestingAdvance = true;
    advanceRequestError = null;

    // Also drops any older list request that is still running.
    void refresh() {
      myAdvancesState.isFetching = false;
      fetchMyAdvances(refresh: true);
    }

    try {
      final response = await _api
          .postRequest(
            ApiConstants.expenseAdvances,
            // No employeeId: the request is for the logged-in user.
            data: <String, dynamic>{
              'amount': amount,
              'purpose': purpose.trim(),
            },
            headers: _authHeader,
          )
          .timeout(_timeout);

      final body = response.data;

      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to send request'
              : 'Invalid response',
        );
      }

      refresh();
      return true;
    } catch (e) {
      debugPrint('REQUEST ADVANCE ERROR: $e');

      advanceRequestError = _errorMessage(e);

      // The server may have saved it even though the reply was late.
      if (e is TimeoutException) refresh();

      return false;
    } finally {
      isRequestingAdvance = false;
    }
  }

  // Returns null on success, or the error message to show.
  Future<String?> cancelAdvance(String id) async {
    cancellingAdvanceIds.add(id);
    _notify();

    // Also drops any older list request that is still running.
    Future<void> refresh() {
      myAdvancesState.isFetching = false;
      return fetchMyAdvances(refresh: true);
    }

    try {
      final response = await _api
          .postRequest(
            ApiConstants.expenseAdvanceCancel(id),
            data: <String, dynamic>{},
            headers: _authHeader,
          )
          .timeout(_timeout);

      final body = response.data;

      if (body is! Map || body['success'] != true) {
        throw Exception(
          body is Map
              ? body['message'] ?? 'Failed to cancel advance'
              : 'Invalid response',
        );
      }

      // Wait, so the card never shows the old status after the loader.
      await refresh();
      return null;
    } catch (e) {
      debugPrint('CANCEL ADVANCE ERROR: $e');

      // The server may have cancelled it even though the reply was late.
      if (e is TimeoutException) await refresh();

      return _errorMessage(e, action: 'cancel');
    } finally {
      cancellingAdvanceIds.remove(id);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  //  DISPOSE
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

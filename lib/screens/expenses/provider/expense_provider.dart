import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../../core/constants/api_service.dart';
import '../../../data/models/expense_category_model.dart';
import '../../../data/models/expense_model.dart';

// State for one tab, so the two lists never overwrite each other.
class ClaimsState {
  List<ExpenseModel> items = [];
  bool isLoading = false;
  bool isLoadingMore = false;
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

  final ApiService _api = ApiService();

  final ClaimsState mine = ClaimsState();
  final ClaimsState team = ClaimsState();

  bool _disposed = false;

  List<ExpenseModel> get myClaims => mine.items;
  List<ExpenseModel> get allClaims => team.items;

  List<ExpenseCategoryModel> categories = [];
  bool isCategoryLoading = false;
  String? categoryError;
  String? categoryActionError;
  // Loads page 1.
  Future<void> getClaims({required bool mine}) => _getClaims(mine, page: 1);

  // Backward compatibility for existing screen calls.
  Future<void> fetchClaims({required bool mine}) => getClaims(mine: mine);

  // Loads the next page and appends it.
  Future<void> loadMore({required bool mine}) async {
    final state = mine ? this.mine : team;

    if (state.isLoading || state.isLoadingMore || !state.hasMore) {
      return;
    }

    await _getClaims(mine, page: state.page + 1);
  }

  Future<void> _getClaims(bool isMine, {required int page}) async {
    final state = isMine ? mine : team;
    final isFirst = page == 1;
    final requestId = ++state.requestId;

    state.isLoading = isFirst;
    state.isLoadingMore = !isFirst;

    if (isFirst) state.error = null;
    state.moreError = null;

    _notify();

    try {
      final response = await _api.getRequest(
        ApiConstants.expenses,
        queryParams: {
          'scope': isMine ? _myScope : _teamScope,
          'page': page,
          'pageSize': _pageSize,
        },
      );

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

      state.page = page;
      state.received = (isFirst ? 0 : state.received) + raw.length;

      final total = data is Map ? data['total'] as num? : null;

      state.hasMore =
          data is Map &&
          raw.isNotEmpty &&
          (total != null ? state.received < total : raw.length >= _pageSize);
    } catch (e) {
      if (requestId != state.requestId) return;

      final message = e.toString().replaceFirst('Exception: ', '');

      if (isFirst) {
        state.error = message;
      } else {
        state.moreError = message;
      }

      debugPrint('EXPENSES ERROR: $e');
    }

    state.isLoading = false;
    state.isLoadingMore = false;

    _notify();
  }

  Future<void> fetchCategories({bool showError = true}) async {
    if (isCategoryLoading) return;

    isCategoryLoading = true;
    categoryError = null;
    _notify();

    try {
      final response = await _api.getRequest(
        ApiConstants.expenseCategories,
        queryParams: {'all': 1},
      );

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
    } catch (e) {
      if (showError) {
        categoryError = e.toString().replaceFirst('Exception: ', '');
      }

      debugPrint('EXPENSE CATEGORIES ERROR: $e');
    } finally {
      isCategoryLoading = false;
      _notify();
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

      final response = await _api.postRequest(
        ApiConstants.expenseCategories,
        data: data,
      );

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

      // Refresh category list after successful creation.
      await fetchCategories(showError: false);

      return true;
    } catch (e) {
      debugPrint('ADD CATEGORY ERROR: $e');

      categoryActionError = e.toString().replaceFirst('Exception: ', '');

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

      final response = await _api.patchRequest(
        '${ApiConstants.expenseCategories}/$id',
        data: data,
      );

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

      // Refresh categories after successful update.
      await fetchCategories(showError: false);

      return true;
    } catch (e) {
      debugPrint('UPDATE CATEGORY ERROR: $e');

      categoryActionError = e.toString().replaceFirst('Exception: ', '');

      return false;
    }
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

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/payroll_componet_model.dart';

class SalaryComponentProvider extends ChangeNotifier {
  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  static const int pageSize = 20;
  static const types = ['EARNING', 'DEDUCTION', 'EMPLOYER_CONTRIBUTION'];
  static const calcs = [
    'FIXED',
    'PERCENT_OF_CTC',
    'PERCENT_OF_BASIC',
    'PERCENT_OF_GROSS',
    'FORMULA',
    'BALANCING',
  ];

  // ───────────── List (infinite scroll) ─────────────

  List<PayRollComponentModel> _items = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  String? error;
  String? loadMoreError;
  int page = 1;
  int total = 0;
  int _loadId = 0;

  List<PayRollComponentModel> get items => _items;
  bool get hasMore => _items.length < total;

  /// Shuru se load. [keepPages] true ho to jitne pages khule the utne hi
  /// dobara aate hain, taaki edit ke baad scroll upar na jaye.
  Future<void> load({bool keepPages = false}) async {
    final lastPage = keepPages ? page : 1;
    final id = ++_loadId;
    isLoading = true;
    isLoadingMore = false;
    error = null;
    loadMoreError = null;
    notifyListeners();

    try {
      final all = <PayRollComponentModel>[];
      var current = 0;
      var count = 0;
      do {
        current++;
        final result = await _fetch(current);
        if (id != _loadId) return;
        all.addAll(result.items);
        count = result.items.isEmpty ? all.length : result.total;
      } while (current < lastPage && all.length < count);

      _items = all;
      page = current;
      total = count;
    } catch (e) {
      if (id != _loadId) return;
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoading || isLoadingMore || !hasMore) return;
    final id = _loadId;
    isLoadingMore = true;
    loadMoreError = null;
    notifyListeners();

    try {
      final result = await _fetch(page + 1);
      if (id != _loadId) return; // beech me refresh ho gaya

      final ids = _items.map((e) => e.id).toSet();
      _items = [..._items, ...result.items.where((e) => !ids.contains(e.id))];
      page++;
      total = result.items.isEmpty ? _items.length : result.total;
    } catch (e) {
      if (id != _loadId) return;
      loadMoreError = _message(e);
    }

    isLoadingMore = false;
    notifyListeners();
  }

  Future<({List<PayRollComponentModel> items, int total})> _fetch(int p) async {
    final data = _data(
      await ApiService().getRequest(
        '${ApiConstants.payrollComponents}?page=$p&pageSize=$pageSize',
        headers: _headers,
      ),
    );
    final list = (data['items'] as List? ?? [])
        .map(
          (e) => PayRollComponentModel.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
    return (
      items: list,
      total: (data['total'] as num?)?.toInt() ?? list.length,
    );
  }

  // ───────────── Add / Edit form ─────────────

  final nameController = TextEditingController();
  final codeController = TextEditingController();
  final valueController = TextEditingController();
  final orderController = TextEditingController();
  String type = 'EARNING';
  String calc = 'FIXED';
  bool partOfPf = false;
  bool partOfEsi = false;
  bool prorate = true;
  bool isSaving = false;
  PayRollComponentModel? editing;

  void initForm([PayRollComponentModel? c]) {
    editing = c;
    nameController.text = c?.name ?? '';
    codeController.text = c?.code ?? '';
    valueController.text = '${c?.value ?? 0}';
    orderController.text = '${c?.sortOrder ?? 0}';
    type = c?.type ?? 'EARNING';
    calc = c?.calc ?? 'FIXED';
    partOfPf = c?.partOfPfWage ?? false;
    partOfEsi = c?.partOfEsiWage ?? false;
    prorate = c?.isProratedByAttendance ?? true;
  }

  void setType(String v) {
    type = v;
    notifyListeners();
  }

  void setCalc(String v) {
    calc = v;
    if (v == 'BALANCING') valueController.text = '0';
    notifyListeners();
  }

  void setPf(bool v) {
    partOfPf = v;
    notifyListeners();
  }

  void setEsi(bool v) {
    partOfEsi = v;
    notifyListeners();
  }

  void setProrate(bool v) {
    prorate = v;
    notifyListeners();
  }

  /// Success par null, fail par error message.
  Future<String?> save() async {
    if (isSaving) return 'Already saving';
    isSaving = true;
    notifyListeners();

    try {
      final old = editing?.toJson();
      final order = int.tryParse(orderController.text.trim()) ?? 0;
      final value = num.tryParse(valueController.text.trim()) ?? 0;

      final body = <String, dynamic>{
        ...?old,
        'name': nameController.text.trim(),
        'code': codeController.text.trim(),
        'type': type,
        'calc': calc,
        'value': value,
        'formula': old?['formula'],
        'isTaxable': old?['isTaxable'] ?? true,
        'partOfPfWage': partOfPf,
        'partOfEsiWage': partOfEsi,
        'isProratedByAttendance': prorate,
        'showOnPayslip': old?['showOnPayslip'] ?? true,
        'sortOrder': order,
        if (old?.containsKey('order') ?? false) 'order': order,
        'isActive': old?['isActive'] ?? true,
      };

      final response = editing == null
          ? await ApiService().postRequest(
              ApiConstants.payrollComponents,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.payrollComponents}/${editing!.id}',
              data: body,
              headers: _headers,
            );
      _data(response);
      await load(keepPages: true);
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Map<String, dynamic> _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }
    final data = body is Map ? body['data'] : null;
    if (data is List) {
      return {'items': data, 'total': data.length};
    }
    return data is Map ? Map<String, dynamic>.from(data) : {};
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
    debugPrint('COMPONENT ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    nameController.dispose();
    codeController.dispose();
    valueController.dispose();
    orderController.dispose();
    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);
  final String message;
}

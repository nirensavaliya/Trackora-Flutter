import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/api_service.dart';
import '../../../core/storage/local_storage.dart';
import '../../../data/models/loans_model.dart';

class LoanProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<Loan> loans = [];
  bool isLoading = false, isSubmitting = false;
  String? error;
  bool _disposed = false;

  List<Loan> get active => loans.where((l) => !l.isPast).toList();
  List<Loan> get past => loans.where((l) => l.isPast).toList();

  /// Read on every call, so a refreshed token is picked up.
  Map<String, dynamic> get _authHeaders {
    final token =
        GetStorageData.readString(GetStorageData.token)?.toString() ?? '';
    return {if (token.isNotEmpty) 'Authorization': 'Bearer $token'};
  }

  /// Returns `data` from a { success, data, message } response.
  dynamic _unwrap(Response response) {
    final body = response.data;
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300 || body is! Map || body['success'] != true) {
      final message = body is Map ? body['message'] : null;
      throw Exception(message ?? 'Request failed ($status)');
    }
    return body['data'];
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> fetchLoans() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final all = <Loan>[];
      var page = 1;
      while (true) {
        final data = _unwrap(await _api.getRequest(
          ApiConstants.loans,
          queryParams: {'page': page, 'pageSize': 100},
          headers: _authHeaders,
        ));
        final items = (data is List ? data : data['items']) as List;
        all.addAll(
            items.map((e) => Loan.fromJson(Map<String, dynamic>.from(e))));
        final total = data is List ? all.length : data['total'] as num;
        if (items.isEmpty || all.length >= total) break;
        page++;
      }
      loans = all;
    } catch (e) {
      error = _message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<Loan> fetchLoan(String id) async {
    final data =
    _unwrap(
      await _api.getRequest(
        '${ApiConstants.loans}/$id',
        headers: _authHeaders,
      ),
    );
    return Loan.fromJson(Map<String, dynamic>.from(data));
  }

  /// Returns null on success, otherwise the error message.
  Future<String?> requestLoan({
    required LoanType type,
    required double principal,
    required double interestRate,
    required int tenureMonths,
    required DateTime start,
    String note = '',
  }) async {
    isSubmitting = true;
    notifyListeners();
    String? failure;
    try {
      _unwrap(await _api.postRequest('${ApiConstants.loans}/request',
          headers: _authHeaders,
          data: {
            'type': type.api,
            'principal': principal,
            'interestRate': interestRate,
            'tenureMonths': tenureMonths,
            'startYear': start.year,
            'startMonth': start.month,
            if (note.isNotEmpty) 'note': note,
          }));
    } catch (e) {
      failure = _message(e);
    }
    isSubmitting = false;
    notifyListeners();
    if (failure == null) await fetchLoans();
    return failure;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
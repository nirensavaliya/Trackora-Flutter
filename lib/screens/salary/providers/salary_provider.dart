import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/salary_finance_model.dart';

class SalaryProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSlipLoading = false;
  bool isSavingBank = false;
  bool isSavingTax = false;
  bool isSubmittingTax = false;
  bool isUploadingProof = false;
  String? errorMessage;
  String? downloadingMonth;
  int slipYear = DateTime.now().year;
  String taxRegime = 'NEW';

  PaymentDetails? payment;
  StatutoryDetails? statutory;
  SalarySetupDetails? salarySetup;
  List<SalarySlipItem> slips = [];
  TaxDeclarationDetails? tax;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {'Authorization': 'Bearer $token', 'accept': 'application/json'};
  }

  String get _today {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  bool _ok(dynamic body) {
    if (body is! Map) return false;
    if (body['success'] == false) return false;
    return body['data'] != null;
  }

  Future<void> load() async {
    final headers = _headers;
    if (headers == null) {
      errorMessage = 'Please login again';
      notifyListeners();
      return;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final errors = <String>[];
    await Future.wait([
      _loadPayment(headers, errors),
      _loadStatutory(headers, errors),
      _loadSalarySetup(headers, errors),
      _loadSlips(headers, errors),
      _loadTax(headers, errors),
    ]);

    if (payment == null &&
        statutory == null &&
        salarySetup == null &&
        tax == null &&
        slips.isEmpty) {
      errorMessage = errors.isEmpty
          ? 'Unable to load salary details'
          : errors.first;
    }

    isLoading = false;
    notifyListeners();
  }

  void setTaxRegime(String regime) {
    final next = normalizeTaxRegime(regime);
    if (next == taxRegime) return;
    taxRegime = next;
    notifyListeners();
  }

  String? _message(dynamic body, String fallback) {
    if (body is Map) {
      final message = body['message']?.toString().trim() ?? '';
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }

  bool _saved(Response response) {
    if (response.statusCode != 200 && response.statusCode != 201) return false;
    final body = response.data;
    if (body is Map && body['success'] == false) return false;
    return true;
  }

  Future<String?> saveBankDetails({
    required String bankName,
    required String branch,
    required String accountNo,
    required String ifsc,
    required String accountType,
    required String nameAsPerBank,
    required String paymentType,
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSavingBank) return 'Bank details are already saving';

    final effectiveFrom = paymentField(payment?.effectiveFrom ?? '');
    final fallbackFrom = paymentField(salarySetup?.effectiveFrom ?? '');
    final payload = {
      'effective_from': effectiveFrom.isNotEmpty ? effectiveFrom : fallbackFrom,
      'payment_type': paymentType.trim().isEmpty ? 'bank' : paymentType.trim(),
      'bank_name': bankName.trim(),
      'branch_name': branch.trim(),
      'account_no': accountNo.trim(),
      'ifsc_code': ifsc.trim(),
      'account_type': accountType.trim(),
      'name_as_per_bank': nameAsPerBank.trim(),
    };

    isSavingBank = true;
    notifyListeners();
    try {
      final response = await ApiService().patchRequest(
        ApiConstants.financePaymentDetails,
        data: payload,
        headers: headers,
      );
      debugPrint('FINANCE PAYMENT SAVE STATUS: ${response.statusCode}');
      debugPrint('FINANCE PAYMENT SAVE BODY: ${response.data}');
      if (!_saved(response)) {
        return _message(response.data, 'Unable to save bank details');
      }

      final saved =
          (payment ??
                  const PaymentDetails(
                    bankName: '',
                    branch: '',
                    accountNo: '',
                    ifsc: '',
                    accountType: '',
                    nameAsPerBank: '',
                    paymentType: '',
                    effectiveFrom: '',
                  ))
              .copyWith(
                bankName: payload['bank_name'],
                branch: payload['branch_name'],
                accountNo: payload['account_no'],
                ifsc: payload['ifsc_code'],
                accountType: payload['account_type'],
                nameAsPerBank: payload['name_as_per_bank'],
                paymentType: payload['payment_type'],
                effectiveFrom: payload['effective_from'],
              );
      payment = saved;
      await _loadPayment(headers, <String>[]);
      final loaded = payment ?? saved;
      payment = loaded.copyWith(
        bankName: paymentField(loaded.bankName).isEmpty
            ? payload['bank_name']
            : loaded.bankName,
        branch: paymentField(loaded.branch).isEmpty
            ? payload['branch_name']
            : loaded.branch,
        accountNo: paymentField(loaded.accountNo).isEmpty
            ? payload['account_no']
            : loaded.accountNo,
        ifsc: paymentField(loaded.ifsc).isEmpty
            ? payload['ifsc_code']
            : loaded.ifsc,
        accountType: paymentField(loaded.accountType).isEmpty
            ? payload['account_type']
            : loaded.accountType,
        nameAsPerBank: paymentField(loaded.nameAsPerBank).isEmpty
            ? payload['name_as_per_bank']
            : loaded.nameAsPerBank,
        paymentType: paymentField(loaded.paymentType).isEmpty
            ? payload['payment_type']
            : loaded.paymentType,
        effectiveFrom: paymentField(loaded.effectiveFrom).isEmpty
            ? payload['effective_from']
            : loaded.effectiveFrom,
      );
      return null;
    } catch (e) {
      debugPrint('FINANCE PAYMENT SAVE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSavingBank = false;
      notifyListeners();
    }
  }

  Future<String?> saveTaxDraft() async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSavingTax) return 'Tax declaration is already saving';

    final payload = {
      'regime': taxRegime,
      'items': tax?.items ?? <String, dynamic>{},
    };

    isSavingTax = true;
    notifyListeners();
    try {
      final response = await ApiService().patchRequest(
        ApiConstants.taxDeclarations,
        data: payload,
        headers: headers,
      );
      debugPrint('FINANCE TAX SAVE STATUS: ${response.statusCode}');
      debugPrint('FINANCE TAX SAVE BODY: ${response.data}');
      if (!_saved(response) || response.data is! Map) {
        return _message(response.data, 'Unable to save tax draft');
      }
      final data = response.data['data'];
      if (data is Map) {
        tax = TaxDeclarationDetails.fromJson(Map<String, dynamic>.from(data));
        taxRegime = normalizeTaxRegime(tax!.regime);
      } else {
        await _loadTax(headers, <String>[]);
      }
      return null;
    } catch (e) {
      debugPrint('FINANCE TAX SAVE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSavingTax = false;
      notifyListeners();
    }
  }

  Future<String?> submitTaxDeclaration() async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSubmittingTax) return 'Tax declaration is already submitting';

    final payload = {
      'regime': taxRegime,
      'items': tax?.items ?? <String, dynamic>{},
      'submit': true,
    };

    isSubmittingTax = true;
    notifyListeners();
    try {
      final response = await ApiService().patchRequest(
        ApiConstants.taxDeclarations,
        data: payload,
        headers: headers,
      );
      debugPrint('FINANCE TAX SUBMIT STATUS: ${response.statusCode}');
      debugPrint('FINANCE TAX SUBMIT BODY: ${response.data}');
      if (!_saved(response) || response.data is! Map) {
        return _message(response.data, 'Unable to submit tax declaration');
      }
      final data = response.data['data'];
      if (data is Map) {
        tax = TaxDeclarationDetails.fromJson(Map<String, dynamic>.from(data));
        taxRegime = normalizeTaxRegime(tax!.regime);
      } else {
        await _loadTax(headers, <String>[]);
      }
      return null;
    } catch (e) {
      debugPrint('FINANCE TAX SUBMIT ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSubmittingTax = false;
      notifyListeners();
    }
  }

  Future<String?> uploadTaxProof({
    required String path,
    required String fileName,
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isUploadingProof) return 'Proof is already uploading';

    isUploadingProof = true;
    notifyListeners();
    try {
      final lower = fileName.toLowerCase();
      final subtype = lower.endsWith('.png')
          ? 'png'
          : lower.endsWith('.webp')
          ? 'webp'
          : 'jpeg';
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          path,
          filename: fileName,
          contentType: DioMediaType('image', subtype),
        ),
      });
      final response = await ApiService().postRequest(
        ApiConstants.taxDeclarationProof,
        data: form,
        headers: headers,
      );
      debugPrint('FINANCE TAX PROOF STATUS: ${response.statusCode}');
      debugPrint('FINANCE TAX PROOF BODY: ${response.data}');
      if (!_saved(response)) {
        return _message(response.data, 'Unable to upload proof');
      }
      final data = response.data is Map ? response.data['data'] : null;
      if (data is Map && data['financialYear'] != null) {
        tax = TaxDeclarationDetails.fromJson(Map<String, dynamic>.from(data));
        taxRegime = normalizeTaxRegime(tax!.regime);
      } else {
        await _loadTax(headers, <String>[]);
      }
      return null;
    } catch (e) {
      debugPrint('FINANCE TAX PROOF ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isUploadingProof = false;
      notifyListeners();
    }
  }

  Future<({Uint8List? bytes, String? error})> downloadOfficialSlip(
    String month,
  ) async {
    final headers = _headers;
    if (headers == null) {
      return (bytes: null, error: 'Please login again');
    }
    if (month.trim().isEmpty) {
      return (bytes: null, error: 'Salary slip month is missing');
    }
    if (downloadingMonth != null) {
      return (bytes: null, error: 'A salary slip is already downloading');
    }

    downloadingMonth = month;
    notifyListeners();
    try {
      final response = await ApiService().postRequest(
        ApiConstants.financeOfficialSalarySlip,
        data: {'month': month},
        headers: {...headers, 'accept': 'application/pdf, application/json'},
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 60),
      );
      final bytes = _asBytes(response.data);
      final contentType =
          response.headers.value('content-type')?.toLowerCase() ?? '';
      debugPrint('FINANCE SLIP PDF STATUS: ${response.statusCode}');
      debugPrint('FINANCE SLIP PDF MONTH: $month');
      debugPrint('FINANCE SLIP PDF TYPE: $contentType');
      debugPrint('FINANCE SLIP PDF BYTES: ${bytes.length}');

      if (response.statusCode != 200 && response.statusCode != 201) {
        return (
          bytes: null,
          error: _messageFromBytes(bytes) ?? 'Unable to download salary slip',
        );
      }
      if (_isPdf(bytes)) {
        return (bytes: Uint8List.fromList(bytes), error: null);
      }

      final decoded = _decodeJson(bytes);
      if (decoded is Map && decoded['success'] == false) {
        return (
          bytes: null,
          error:
              decoded['message']?.toString() ??
              'Unable to download salary slip',
        );
      }
      final embedded = _pdfFromJson(decoded);
      if (embedded != null) {
        return (bytes: embedded, error: null);
      }
      return (
        bytes: null,
        error: _messageFromBytes(bytes) ?? 'Salary slip PDF was not returned',
      );
    } catch (e) {
      debugPrint('FINANCE SLIP PDF ERROR: $e');
      return (bytes: null, error: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      downloadingMonth = null;
      notifyListeners();
    }
  }

  List<int> _asBytes(dynamic data) {
    if (data is Uint8List) return data;
    if (data is List<int>) return data;
    if (data is String) return utf8.encode(data);
    return const [];
  }

  bool _isPdf(List<int> bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;
  }

  dynamic _decodeJson(List<int> bytes) {
    if (bytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }

  String? _messageFromBytes(List<int> bytes) {
    final decoded = _decodeJson(bytes);
    if (decoded is Map) {
      final message = decoded['message']?.toString().trim() ?? '';
      if (message.isNotEmpty) return message;
    }
    return null;
  }

  Uint8List? _pdfFromJson(dynamic decoded) {
    if (decoded is! Map) return null;
    final candidates = <dynamic>[
      decoded['data'],
      decoded['pdf'],
      decoded['file'],
      if (decoded['data'] is Map) (decoded['data'] as Map)['pdf'],
      if (decoded['data'] is Map) (decoded['data'] as Map)['file'],
      if (decoded['data'] is Map) (decoded['data'] as Map)['content'],
    ];
    for (final candidate in candidates) {
      if (candidate is! String || candidate.trim().isEmpty) continue;
      final raw = candidate.contains(',')
          ? candidate.substring(candidate.indexOf(',') + 1)
          : candidate;
      try {
        final bytes = base64Decode(raw);
        if (_isPdf(bytes)) return bytes;
      } catch (_) {}
    }
    return null;
  }

  Future<void> changeSlipYear(int year) async {
    if (year == slipYear || year < 2000) return;
    slipYear = year;
    final headers = _headers;
    if (headers == null) return;
    isSlipLoading = true;
    notifyListeners();
    await _loadSlips(headers, <String>[]);
    isSlipLoading = false;
    notifyListeners();
  }

  Future<void> _loadPayment(
    Map<String, String> headers,
    List<String> errors,
  ) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.financePaymentDetails,
        headers: headers,
      );
      debugPrint('FINANCE PAYMENT STATUS: ${response.statusCode}');
      debugPrint('FINANCE PAYMENT BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load payment details');
      }
      payment = PaymentDetails.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );
    } catch (e) {
      payment = null;
      errors.add(e.toString().replaceFirst('Exception: ', ''));
      debugPrint('FINANCE PAYMENT ERROR: $e');
    }
  }

  Future<void> _loadStatutory(
    Map<String, String> headers,
    List<String> errors,
  ) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.financeStatutoryDetails,
        queryParams: {'current_date': _today},
        headers: headers,
      );
      debugPrint('FINANCE STATUTORY STATUS: ${response.statusCode}');
      debugPrint('FINANCE STATUTORY BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load statutory details');
      }
      statutory = StatutoryDetails.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );
    } catch (e) {
      statutory = null;
      errors.add(e.toString().replaceFirst('Exception: ', ''));
      debugPrint('FINANCE STATUTORY ERROR: $e');
    }
  }

  Future<void> _loadSalarySetup(
    Map<String, String> headers,
    List<String> errors,
  ) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.financeSalarySetupTimeline,
        queryParams: {'current_date': _today},
        headers: headers,
      );
      debugPrint('FINANCE SALARY SETUP STATUS: ${response.statusCode}');
      debugPrint('FINANCE SALARY SETUP BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load salary setup');
      }
      final list = response.data['data'] as List? ?? [];
      Map<String, dynamic>? selected;
      for (final raw in list) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        if (item['salary_revision_status']?.toString() == 'current') {
          selected = item;
          break;
        }
        selected ??= item;
      }
      salarySetup = selected == null
          ? null
          : SalarySetupDetails.fromTimeline(selected);
    } catch (e) {
      salarySetup = null;
      errors.add(e.toString().replaceFirst('Exception: ', ''));
      debugPrint('FINANCE SALARY SETUP ERROR: $e');
    }
  }

  Future<void> _loadSlips(
    Map<String, String> headers,
    List<String> errors,
  ) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.financeSalarySlipList,
        queryParams: {'year': slipYear},
        headers: headers,
      );
      debugPrint('FINANCE SLIPS STATUS: ${response.statusCode}');
      debugPrint('FINANCE SLIPS BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load salary slips');
      }
      final list = response.data['data'] as List? ?? [];
      slips = list
          .whereType<Map>()
          .map((e) => SalarySlipItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      slips = [];
      errors.add(e.toString().replaceFirst('Exception: ', ''));
      debugPrint('FINANCE SLIPS ERROR: $e');
    }
  }

  Future<void> _loadTax(
    Map<String, String> headers,
    List<String> errors,
  ) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.taxDeclarations,
        headers: headers,
      );
      debugPrint('FINANCE TAX STATUS: ${response.statusCode}');
      debugPrint('FINANCE TAX BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load tax declaration');
      }
      tax = TaxDeclarationDetails.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );
      taxRegime = normalizeTaxRegime(tax!.regime);
    } catch (e) {
      tax = null;
      errors.add(e.toString().replaceFirst('Exception: ', ''));
      debugPrint('FINANCE TAX ERROR: $e');
    }
  }
}

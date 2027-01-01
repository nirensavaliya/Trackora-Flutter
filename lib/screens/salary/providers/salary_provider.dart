import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/salary_finance_model.dart';
import 'package:trackora/data/models/salary_timeline_model.dart';

import '../../../data/models/loan_model.dart';
import '../../../data/models/manage_tax_model.dart';
import '../../../data/models/previous_employment_model.dart';
import '../../../data/models/salary_template_model.dart';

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
  List<SalaryRevision> revisions = [];
  List<SalarySlipItem> slips = [];
  TaxDeclarationDetails? tax;

  DeclarationSummary? declarations;
  bool isDeclarationLoading = false;
  bool isChangingRegime = false;
  String? declarationError;

  // fields
  List<SalaryTemplate> templates = [];
  bool isTemplatesLoading = false;
  String? templatesError;

  bool isDownloadingForm16 = false;
  String form16Year = _previousFinancialYear();


  List<DeclarationEntry> reviewItems = [];
  String reviewStatus = 'DECLARED';
  int reviewTotal = 0;
  int _reviewPage = 0;
  int _reviewRequest = 0;
  bool isReviewLoading = false;
  String? reviewError;

  bool get isManager {
    final role = (GetStorageData.readString(GetStorageData.userType) ?? '')
        .toString()
        .trim()
        .toUpperCase();
    return role == 'HR' || role == 'ADMIN';
  }

  static String currentFinancialYear() {
    final now = DateTime.now();
    final start = now.month >= 4 ? now.year : now.year - 1;
    return '$start-${((start + 1) % 100).toString().padLeft(2, '0')}';
  }
// Form 16 is for a completed year, so default to the previous FY
  static String _previousFinancialYear() {
    final start = int.parse(currentFinancialYear().substring(0, 4)) - 1;
    return '$start-${((start + 1) % 100).toString().padLeft(2, '0')}';
  }

  void changeForm16Year(String year) {
    form16Year = year;
    notifyListeners();
  }

  String declarationYear = currentFinancialYear();
  String prevYear = currentFinancialYear();
  String? prevEmployeeId;
  PreviousEmploymentData? previousEmployment;
  List<OpeningBalance> openingBalances = [];
  bool isPrevLoading = false;
  bool prevLoaded = false;
  String? prevError;
  int _prevRequest = 0;

  OpeningBalance? get selectedOpening {
    final id = prevEmployeeId;
    if (id == null) return null;
    for (final item in openingBalances) {
      if (item.employeeId == id) return item;
    }
    return null;
  }

  List<LoanItem> loans = [];
  String? loanError;

  TaxComputation? computation;
  String computationRegime = 'NEW';
  bool isComputationLoading = false;
  String? computationError;
  String? _pickedRegime;
  int _computationRequest = 0;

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
      _loadComputation(headers),
      _loadDeclarations(headers),
      _loadLoans(headers),
      if (isManager) _loadTemplates(headers),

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
  // new method
  Future<void> _loadTemplates(Map<String, String> headers) async {
    isTemplatesLoading = true;
    templatesError = null;
    notifyListeners();
    try {
      final response = await ApiService().getRequest(
        ApiConstants.payrollTemplates,
        queryParams: {'page': 1, 'pageSize': 20},
        headers: headers,
      );
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(
          _message(response.data, 'Unable to load salary structures'),
        );
      }
      final items = response.data['data']['items'] as List? ?? [];
      templates = [
        for (final item in items)
          if (item is Map)
            SalaryTemplate.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (e) {
      templates = [];
      templatesError = e.toString().replaceFirst('Exception: ', '');
    }
    isTemplatesLoading = false;
    notifyListeners();
  }
  Future<({Uint8List? bytes, String? error})> downloadForm16() async {
    final headers = _headers;
    if (headers == null) return (bytes: null, error: 'Please login again');
    if (isDownloadingForm16) {
      return (bytes: null, error: 'Form 16 is already downloading');
    }

    isDownloadingForm16 = true;
    notifyListeners();
    try {
      final response = await ApiService().getRequest(
        ApiConstants.form16,
        queryParams: {'financialYear': form16Year},
        headers: {...headers, 'accept': 'application/pdf, application/json'},
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 60),
        validateStatus: (_) => true, // lets us read the server's 400 message
      );
      final bytes = _asBytes(response.data);
      debugPrint('FORM16 STATUS: ${response.statusCode}');
      debugPrint('FORM16 TYPE: ${response.headers.value('content-type')}');

      if (response.statusCode != 200) {
        return (
        bytes: null,
        error: _messageFromBytes(bytes) ?? 'Unable to download Form 16',
        );
      }
      if (_isPdf(bytes)) {
        return (bytes: Uint8List.fromList(bytes), error: null);
      }
      final embedded = _pdfFromJson(_decodeJson(bytes));
      if (embedded != null) return (bytes: embedded, error: null);

      debugPrint('FORM16 BODY: ${utf8.decode(bytes, allowMalformed: true)}');
      return (bytes: null, error: 'Form 16 PDF was not returned');
    } catch (e) {
      debugPrint('FORM16 ERROR: $e');
      return (bytes: null, error: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      isDownloadingForm16 = false;
      notifyListeners();
    }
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
      await _loadComputation(headers);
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
      await _loadComputation(headers);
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

  Future<void> changeComputationRegime(String regime) async {
    final headers = _headers;
    if (headers == null) return;
    _pickedRegime = regime;
    computationRegime = regime;
    computation = null;
    await _loadComputation(headers);
  }

  void selectPrevEmployee(String? employeeId) {
    if (employeeId == prevEmployeeId) return;
    prevEmployeeId = employeeId;
    loadPreviousEmployment();
  }

  Future<void> _loadOpeningBalances(Map<String, String> headers) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.payrollOpeningBalances,
        queryParams: {'financialYear': prevYear},
        headers: headers,
      );
      final data = response.data;
      if (response.statusCode == 200 &&
          data is Map &&
          data['success'] == true &&
          data['data'] is List) {
        openingBalances = [
          for (final item in data['data'] as List)
            if (item is Map)
              OpeningBalance.fromJson(Map<String, dynamic>.from(item)),
        ];
      }
    } catch (e) {
      debugPrint('OPENING BALANCES ERROR: $e');
    }
  }

  Future<void> loadPreviousEmployment({String? year}) async {
    final headers = _headers;
    if (headers == null) return;
    final refreshList = isManager && (year != null || !prevLoaded);
    if (year != null) prevYear = year;

    final request = ++_prevRequest;
    isPrevLoading = true;
    prevError = null;
    notifyListeners();

    try {
      if (refreshList) {
        await _loadOpeningBalances(headers);
        if (request != _prevRequest) return;
        if (prevEmployeeId != null && selectedOpening == null) {
          prevEmployeeId = null;
        }
      }

      final employeeId = prevEmployeeId;
      final response = await ApiService().getRequest(
        employeeId == null
            ? ApiConstants.previousEmployment
            : ApiConstants.employeePreviousEmployment,
        queryParams: {
          if (employeeId != null) 'employeeId': employeeId,
          'financialYear': prevYear,
        },
        headers: headers,
      );
      if (request != _prevRequest) return;
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(
          _message(response.data, 'Unable to load previous employment'),
        );
      }
      previousEmployment = PreviousEmploymentData.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );
      prevLoaded = true;
    } catch (e) {
      if (request != _prevRequest) return;
      previousEmployment = null;
      prevError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('PREVIOUS EMPLOYMENT ERROR: $e');
    }

    if (request != _prevRequest) return;
    isPrevLoading = false;
    notifyListeners();
  }

  Future<void> _loadComputation(Map<String, String> headers) async {
    final request = ++_computationRequest;
    isComputationLoading = true;
    computationError = null;
    notifyListeners();

    try {
      // Pehli baar regime nahi bhejte, taaki server employee ka regime de
      final response = await ApiService().getRequest(
        '${ApiConstants.taxDeclarations}/computation',
        queryParams: _pickedRegime == null ? null : {'regime': _pickedRegime},
        headers: headers,
      );
      debugPrint('TAX COMPUTATION STATUS: ${response.statusCode}');
      debugPrint('TAX COMPUTATION BODY: ${response.data}');
      if (request != _computationRequest) return;
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load tax computation');
      }
      computation = TaxComputation.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );
      computationRegime = computation!.regime;
    } catch (e) {
      if (request != _computationRequest) return;
      computation = null;
      computationError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('TAX COMPUTATION ERROR: $e');
    }

    isComputationLoading = false;
    notifyListeners();
  }

  Future<void> _loadDeclarations(Map<String, String> headers) async {
    isDeclarationLoading = declarations == null;
    declarationError = null;
    notifyListeners();
    try {
      final response = await ApiService().getRequest(
        '${ApiConstants.taxDeclarations}/schemes',
        queryParams: {'financialYear': declarationYear},
        headers: headers,
      );
      debugPrint('TAX SCHEMES STATUS: ${response.statusCode}');
      debugPrint('TAX SCHEMES BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load declarations');
      }
      declarations = DeclarationSummary.fromJson(
        Map<String, dynamic>.from(response.data['data'] as Map),
      );
    } catch (e) {
      declarations = null;
      declarationError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('TAX SCHEMES ERROR: $e');
    }
    isDeclarationLoading = false;
    notifyListeners();
  }

  /// null = success, warna server ka error message
  Future<String?> changeDeclarationRegime(String regime) async {
    final headers = _headers;
    final current = declarations;
    if (headers == null) return 'Please login again';
    if (current == null || isChangingRegime) return null;

    isChangingRegime = true;
    notifyListeners();
    try {
      final response = await ApiService().patchRequest(
        ApiConstants.taxDeclarations,
        data: {'regime': regime, 'financialYear': current.financialYear},
        headers: headers,
      );
      debugPrint('TAX REGIME STATUS: ${response.statusCode}');
      debugPrint('TAX REGIME BODY: ${response.data}');
      if (!_saved(response)) {
        return _message(response.data, 'Unable to change tax regime');
      }
      await Future.wait([
        _loadDeclarations(headers),
        _loadTax(headers, <String>[]),
        _loadComputation(headers),
      ]);
      return null;
    } on DioException catch (e) {
      return _message(e.response?.data, 'Unable to change tax regime');
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isChangingRegime = false;
      notifyListeners();
    }
  }

  Future<void> changeDeclarationYear(String year, {required bool review}) async {
    final headers = _headers;
    if (headers == null || year == declarationYear) return;
    declarationYear = year;
    declarations = null;
    await Future.wait([
      _loadDeclarations(headers),
      if (review) loadReview(),
    ]);
  }

  Future<void> loadReview({String? status, bool more = false}) async {
    final headers = _headers;
    if (headers == null || !isManager) return;
    if (more && isReviewLoading) return;

    final request = ++_reviewRequest;
    reviewStatus = status ?? reviewStatus;
    final page = more ? _reviewPage + 1 : 1;
    if (!more) {
      reviewItems = [];
      reviewTotal = 0;
    }
    isReviewLoading = true;
    reviewError = null;
    notifyListeners();

    try {
      // Review wala path 'me' ke bina hai
      final url = ApiConstants.taxDeclarations.replaceFirst(
        'me/tax-declarations',
        'tax-declarations',
      );
      final response = await ApiService().getRequest(
        '$url/entries',
        queryParams: {
          'status': reviewStatus,
          'financialYear': declarationYear,
          'page': page,
          'pageSize': 20,
        },
        headers: headers,
      );
      debugPrint('TAX REVIEW STATUS: ${response.statusCode}');
      debugPrint('TAX REVIEW BODY: ${response.data}');
      if (request != _reviewRequest) return;
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception('Unable to load declarations');
      }
      final data = response.data['data'] as Map;
      final items = (data['items'] as List? ?? [])
          .whereType<Map>()
          .map((e) => DeclarationEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      reviewItems = [...reviewItems, ...items];
      reviewTotal = num.tryParse('${data['total']}')?.toInt() ?? 0;
      _reviewPage = page;
    } catch (e) {
      if (request != _reviewRequest) return;
      reviewError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('TAX REVIEW ERROR: $e');
    }
    isReviewLoading = false;
    notifyListeners();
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
      revisions = list
          .whereType<Map>()
          .map((e) => SalaryRevision.fromJson(Map<String, dynamic>.from(e)))
          .toList();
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
      revisions = [];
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

  Future<void> _loadLoans(Map<String, String> headers) async {
    loanError = null;
    try {
      final response = await ApiService().getRequest(
        ApiConstants.loans,
        headers: headers,
      );
      debugPrint('LOANS STATUS: ${response.statusCode}');
      debugPrint('LOANS BODY: ${response.data}');
      final body = response.data;
      if (response.statusCode != 200 || body is! Map || body['success'] == false) {
        throw Exception(_message(body, 'Unable to load loans'));
      }
      final data = body['data'];
      final list = data is List
          ? data
          : data is Map
          ? (data['items'] ?? data['loans'] ?? const []) as List
          : const [];
      loans = [
        for (final item in list)
          if (item is Map) LoanItem.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (e) {
      loans = [];
      loanError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('LOANS ERROR: $e');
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
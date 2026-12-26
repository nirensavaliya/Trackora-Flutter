import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/SettingMe_model.dart';
import 'package:trackora/data/models/company_settings_model.dart';

class PtRegistrationRow {
  PtRegistrationRow({this.stateCode, String registrationNumber = ''})
    : numberController = TextEditingController(text: registrationNumber);

  String? stateCode;
  final TextEditingController numberController;

  void dispose() => numberController.dispose();
}

class CompanyProfileProvider extends ChangeNotifier {
  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  static const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const workingDaysRules = {
    'CALENDAR_DAYS': 'Calendar days in the month',
    'WORKING_DAYS': 'Working days (excl. weekly offs & holidays)',
    'FIXED_26': 'Fixed 26 Days',
    'FIXED_30': 'Fixed 30 days',
  };

  static const payrollDayBases = {
    'CALENDAR_DAYS': 'Calendar days',
    'FIXED_26': 'Fixed 26',
    'FIXED_30': 'Fixed 30',
  };

  bool isLoading = false;
  bool isSaving = false;
  String? error;

  CompanyData? tenant;
  CompanySettings? settings;
  List<BranchState> states = [];

  final displayNameController = TextEditingController();
  final legalNameController = TextEditingController();
  final panController = TextEditingController();
  final tanController = TextEditingController();
  final gstinController = TextEditingController();
  final pfController = TextEditingController();
  final esicController = TextEditingController();
  final payrollCycleController = TextEditingController();
  final timezoneController = TextEditingController();
  final optionalHolidaysController = TextEditingController();
  final taxCutoffDayController = TextEditingController();
  final proofStartDayController = TextEditingController();
  final proofEndDayController = TextEditingController();

  bool require2fa = false;
  int financialYearStartMonth = 4;
  int leaveYearStartMonth = 4;
  String workingDaysRule = 'CALENDAR_DAYS';
  String payrollDayBasis = 'CALENDAR_DAYS';
  int taxRegimeCutoffMonth = 7;
  int taxProofWindowStartMonth = 4;
  int taxProofWindowEndMonth = 1;
  String? logoUrl;
  String? localLogoPath;
  final List<PtRegistrationRow> ptRows = [];

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        ApiService().getRequest(
          ApiConstants.companySettings,
          headers: _headers,
        ),
        ApiService().getRequest(ApiConstants.tenants, headers: _headers),
        ApiService().getRequest(ApiConstants.branchStates, headers: _headers),
      ]);

      final settingsData = _mapData(results[0]);
      final tenantData = _mapData(results[1]);
      final statesData = _listData(results[2]);

      settings = CompanySettings.fromJson(settingsData);
      tenant = CompanyData.fromJson(tenantData);
      states = statesData
          .map((e) => BranchState.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((s) => s.code.isNotEmpty)
          .toList();
      _fillForm();
    } catch (e) {
      error = _message(e);
    }

    isLoading = false;
    notifyListeners();
  }

  void setRequire2fa(bool value) {
    require2fa = value;
    notifyListeners();
  }

  void setFinancialYearStartMonth(int value) {
    financialYearStartMonth = value;
    notifyListeners();
  }

  void setLeaveYearStartMonth(int value) {
    leaveYearStartMonth = value;
    notifyListeners();
  }

  void setWorkingDaysRule(String value) {
    workingDaysRule = value;
    notifyListeners();
  }

  void setPayrollDayBasis(String value) {
    payrollDayBasis = value;
    notifyListeners();
  }

  void setTaxRegimeCutoffMonth(int value) {
    taxRegimeCutoffMonth = value;
    notifyListeners();
  }

  void setProofStartMonth(int value) {
    taxProofWindowStartMonth = value;
    notifyListeners();
  }

  void setProofEndMonth(int value) {
    taxProofWindowEndMonth = value;
    notifyListeners();
  }

  void setPtState(int index, String? code) {
    if (index < 0 || index >= ptRows.length) return;
    ptRows[index].stateCode = code;
    notifyListeners();
  }

  void addPtRow() {
    ptRows.add(PtRegistrationRow());
    notifyListeners();
  }

  void removePtRow(int index) {
    if (index < 0 || index >= ptRows.length) return;
    ptRows.removeAt(index).dispose();
    if (ptRows.isEmpty) ptRows.add(PtRegistrationRow());
    notifyListeners();
  }

  Future<void> pickLogo() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (image == null) return;
    localLogoPath = image.path;
    notifyListeners();
  }

  /// Display name already has PATCH /tenants/me.
  /// Company-settings update API was not provided, so those fields stay local.
  Future<String?> save() async {
    if (isSaving) return 'Already saving';
    final name = displayNameController.text.trim();
    if (name.isEmpty) return 'Display name is required';

    isSaving = true;
    notifyListeners();

    try {
      final current = tenant;
      if (current != null && current.name != name) {
        final response = await ApiService().patchRequest(
          ApiConstants.tenants,
          data: {
            'name': name,
            'officeLat': current.officeLat,
            'officeLng': current.officeLng,
            'geoFenceRadiusMeters': current.geoFenceRadiusMeters,
            'lateAfterMinutes': current.lateAfterMinutes,
          },
          headers: _headers,
        );
        _mapData(response);
        tenant = CompanyData(
          id: current.id,
          name: name,
          clientCode: current.clientCode,
          slug: current.slug,
          status: current.status,
          officeLat: current.officeLat,
          officeLng: current.officeLng,
          geoFenceRadiusMeters: current.geoFenceRadiusMeters,
          lateAfterMinutes: current.lateAfterMinutes,
          createdAt: current.createdAt,
          updatedAt: current.updatedAt,
        );
      }
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  void _fillForm() {
    final data = settings;
    final company = tenant;
    if (data == null) return;

    displayNameController.text = company?.name ?? '';
    legalNameController.text = data.legalName;
    panController.text = data.pan ?? '';
    tanController.text = data.tan ?? '';
    gstinController.text = data.gstin ?? '';
    pfController.text = data.pfEstablishmentCode ?? '';
    esicController.text = data.esicEmployerCode ?? '';
    payrollCycleController.text = '${data.payrollCycleDay}';
    timezoneController.text = data.timezone;
    optionalHolidaysController.text = '${data.optionalHolidaysPerYear}';
    taxCutoffDayController.text = '${data.taxRegimeCutoffDay}';
    proofStartDayController.text = '${data.taxProofWindowStartDay}';
    proofEndDayController.text = '${data.taxProofWindowEndDay}';

    require2fa = data.require2faForPrivileged;
    financialYearStartMonth = data.financialYearStartMonth;
    leaveYearStartMonth = data.leaveYearStartMonth;
    workingDaysRule = data.workingDaysRule;
    payrollDayBasis = data.payrollDayBasis;
    taxRegimeCutoffMonth = data.taxRegimeCutoffMonth;
    taxProofWindowStartMonth = data.taxProofWindowStartMonth;
    taxProofWindowEndMonth = data.taxProofWindowEndMonth;
    logoUrl = data.logoUrl;
    localLogoPath = null;

    for (final row in ptRows) {
      row.dispose();
    }
    ptRows
      ..clear()
      ..addAll([
        for (final entry in data.ptRegistrationNumbers.entries)
          PtRegistrationRow(
            stateCode: entry.key,
            registrationNumber: entry.value,
          ),
      ]);
    if (ptRows.isEmpty) ptRows.add(PtRegistrationRow());
  }

  Map<String, dynamic> _mapData(dynamic response) {
    final body = _checkedBody(response);
    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  List<dynamic> _listData(dynamic response) {
    final body = _checkedBody(response);
    final data = body['data'];
    return data is List ? data : const [];
  }

  Map<String, dynamic> _checkedBody(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }
    return body is Map ? Map<String, dynamic>.from(body) : {};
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
    debugPrint('COMPANY PROFILE ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    for (final controller in [
      displayNameController,
      legalNameController,
      panController,
      tanController,
      gstinController,
      pfController,
      esicController,
      payrollCycleController,
      timezoneController,
      optionalHolidaysController,
      taxCutoffDayController,
      proofStartDayController,
      proofEndDayController,
    ]) {
      controller.dispose();
    }
    for (final row in ptRows) {
      row.dispose();
    }
    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);
  final String message;
}

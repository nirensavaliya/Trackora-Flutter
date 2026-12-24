class CompanySettings {
  const CompanySettings({
    required this.id,
    required this.legalName,
    this.logoUrl,
    this.pan,
    this.tan,
    this.gstin,
    this.pfEstablishmentCode,
    this.esicEmployerCode,
    required this.ptRegistrationNumbers,
    required this.financialYearStartMonth,
    required this.leaveYearStartMonth,
    required this.payrollCycleDay,
    required this.workingDaysRule,
    required this.timezone,
    required this.optionalHolidaysPerYear,
    required this.payrollDayBasis,
    required this.taxRegimeCutoffMonth,
    required this.taxRegimeCutoffDay,
    required this.taxProofWindowStartMonth,
    required this.taxProofWindowStartDay,
    required this.taxProofWindowEndMonth,
    required this.taxProofWindowEndDay,
    required this.require2faForPrivileged,
  });

  final String id;
  final String legalName;
  final String? logoUrl;
  final String? pan;
  final String? tan;
  final String? gstin;
  final String? pfEstablishmentCode;
  final String? esicEmployerCode;
  final Map<String, String> ptRegistrationNumbers;
  final int financialYearStartMonth;
  final int leaveYearStartMonth;
  final int payrollCycleDay;
  final String workingDaysRule;
  final String timezone;
  final int optionalHolidaysPerYear;
  final String payrollDayBasis;
  final int taxRegimeCutoffMonth;
  final int taxRegimeCutoffDay;
  final int taxProofWindowStartMonth;
  final int taxProofWindowStartDay;
  final int taxProofWindowEndMonth;
  final int taxProofWindowEndDay;
  final bool require2faForPrivileged;

  factory CompanySettings.fromJson(Map<String, dynamic> json) {
    return CompanySettings(
      id: json['id']?.toString() ?? '',
      legalName: json['legalName']?.toString() ?? '',
      logoUrl: _text(json['logoUrl']),
      pan: _text(json['pan']),
      tan: _text(json['tan']),
      gstin: _text(json['gstin']),
      pfEstablishmentCode: _text(json['pfEstablishmentCode']),
      esicEmployerCode: _text(json['esicEmployerCode']),
      ptRegistrationNumbers: _ptMap(json['ptRegistrationNumbers']),
      financialYearStartMonth: _int(json['financialYearStartMonth'], 4),
      leaveYearStartMonth: _int(json['leaveYearStartMonth'], 4),
      payrollCycleDay: _int(json['payrollCycleDay'], 1),
      workingDaysRule: json['workingDaysRule']?.toString() ?? 'CALENDAR_DAYS',
      timezone: json['timezone']?.toString() ?? 'Asia/Kolkata',
      optionalHolidaysPerYear: _int(json['optionalHolidaysPerYear'], 0),
      payrollDayBasis: json['payrollDayBasis']?.toString() ?? 'CALENDAR_DAYS',
      taxRegimeCutoffMonth: _int(json['taxRegimeCutoffMonth'], 7),
      taxRegimeCutoffDay: _int(json['taxRegimeCutoffDay'], 31),
      taxProofWindowStartMonth: _int(json['taxProofWindowStartMonth'], 4),
      taxProofWindowStartDay: _int(json['taxProofWindowStartDay'], 1),
      taxProofWindowEndMonth: _int(json['taxProofWindowEndMonth'], 1),
      taxProofWindowEndDay: _int(json['taxProofWindowEndDay'], 31),
      require2faForPrivileged: json['require2faForPrivileged'] == true,
    );
  }

  static String? _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty || text == 'null' ? null : text;
  }

  static int _int(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  static Map<String, String> _ptMap(dynamic raw) {
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (entry.key.toString().trim().isNotEmpty)
          entry.key.toString(): entry.value?.toString() ?? '',
    };
  }
}

class BranchState {
  const BranchState({required this.code, required this.name});

  final String code;
  final String name;

  factory BranchState.fromJson(Map<String, dynamic> json) {
    return BranchState(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

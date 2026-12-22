String financeText(dynamic value, {String fallback = '—'}) {
  if (value == null) return fallback;
  final text = value.toString().trim();
  if (text.isEmpty || text == 'null') return fallback;
  return text;
}

String financeYesNo(dynamic value) {
  if (value == true || value == 'true' || value == 1 || value == '1') {
    return 'Yes';
  }
  if (value == false || value == 'false' || value == 0 || value == '0') {
    return 'No';
  }
  return '—';
}

String financeMoney(dynamic value) {
  final amount = num.tryParse('$value');
  if (amount == null) return '—';
  final whole = amount.round().toString();
  final digits = whole.replaceAll('-', '');
  final negative = amount < 0;
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    grouped = '${parts.join(',')},$last3';
  }
  return '${negative ? '-' : ''}₹$grouped';
}

class PaymentDetails {
  final String bankName;
  final String branch;
  final String accountNo;
  final String ifsc;
  final String accountType;
  final String nameAsPerBank;
  final String paymentType;
  final String effectiveFrom;

  const PaymentDetails({
    required this.bankName,
    required this.branch,
    required this.accountNo,
    required this.ifsc,
    required this.accountType,
    required this.nameAsPerBank,
    required this.paymentType,
    required this.effectiveFrom,
  });

  factory PaymentDetails.fromJson(Map<String, dynamic> json) {
    String pick(List<String> keys) {
      for (final key in keys) {
        final value = financeText(json[key], fallback: '');
        if (value.isNotEmpty) return value;
      }
      return '';
    }

    return PaymentDetails(
      bankName: pick(const ['bank_name', 'bankName']),
      branch: pick(const ['branch', 'branch_name', 'branchName']),
      accountNo: pick(const ['account_no', 'accountNo', 'account_number']),
      ifsc: pick(const ['ifsc', 'ifsc_code', 'ifscCode']),
      accountType: pick(const ['account_type', 'accountType']),
      nameAsPerBank: pick(const [
        'name_as_per_bank',
        'nameAsPerBank',
        'account_holder_name',
      ]),
      paymentType: pick(const ['payment_type', 'paymentType']),
      effectiveFrom: pick(const ['effective_from', 'effectiveFrom']),
    );
  }

  PaymentDetails copyWith({
    String? bankName,
    String? branch,
    String? accountNo,
    String? ifsc,
    String? accountType,
    String? nameAsPerBank,
    String? paymentType,
    String? effectiveFrom,
  }) {
    return PaymentDetails(
      bankName: bankName ?? this.bankName,
      branch: branch ?? this.branch,
      accountNo: accountNo ?? this.accountNo,
      ifsc: ifsc ?? this.ifsc,
      accountType: accountType ?? this.accountType,
      nameAsPerBank: nameAsPerBank ?? this.nameAsPerBank,
      paymentType: paymentType ?? this.paymentType,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    );
  }
}

String paymentField(String value) {
  final text = value.trim();
  if (text.isEmpty || text == '—' || text == 'null') return '';
  return text;
}

class StatutoryDetails {
  final bool? pfApplicable;
  final String pfAccountNo;
  final String uanNo;
  final bool? esicApplicable;
  final String esicNo;
  final bool? ptApplicable;
  final bool? tdsApplicable;
  final String taxRegime;

  const StatutoryDetails({
    required this.pfApplicable,
    required this.pfAccountNo,
    required this.uanNo,
    required this.esicApplicable,
    required this.esicNo,
    required this.ptApplicable,
    required this.tdsApplicable,
    required this.taxRegime,
  });

  factory StatutoryDetails.fromJson(Map<String, dynamic> json) =>
      StatutoryDetails(
        pfApplicable: json['pf_applicable'] as bool?,
        pfAccountNo: financeText(json['pf_account_no']),
        uanNo: financeText(json['uan_no']),
        esicApplicable: json['esic_applicable'] as bool?,
        esicNo: financeText(json['esic_no']),
        ptApplicable: json['pt_applicable'] as bool?,
        tdsApplicable: json['tds_applicable'] as bool?,
        taxRegime: financeText(json['tax_regime_type']),
      );
}

class SalarySetupDetails {
  final String status;
  final String effectiveFrom;
  final String calculation;
  final String actualSalary;
  final String bankSalary;
  final String structure;
  final String grossSalary;

  const SalarySetupDetails({
    required this.status,
    required this.effectiveFrom,
    required this.calculation,
    required this.actualSalary,
    required this.bankSalary,
    required this.structure,
    required this.grossSalary,
  });

  factory SalarySetupDetails.fromTimeline(Map<String, dynamic> json) {
    final setup = json['salary_setup'] is Map
        ? Map<String, dynamic>.from(json['salary_setup'] as Map)
        : <String, dynamic>{};
    final details = json['salary_details'] is Map
        ? Map<String, dynamic>.from(json['salary_details'] as Map)
        : <String, dynamic>{};
    final allocations = details['salary_component_allocations'] as List? ?? [];
    dynamic gross;
    for (final raw in allocations) {
      if (raw is! Map) continue;
      final name =
          raw['salary_structure_component_allocation_name']?.toString() ?? '';
      if (name.toLowerCase().contains('gross')) {
        gross = raw['salary_component_value'];
        break;
      }
    }
    gross ??= setup['actual_salary'];

    final revision = financeText(json['salary_revision_status'], fallback: '');
    final request = financeText(json['request_status'], fallback: '');
    final status = [revision, request].where((e) => e.isNotEmpty).join(' · ');

    return SalarySetupDetails(
      status: status.isEmpty ? '—' : status,
      effectiveFrom: financeText(
        setup['effective_from'] ?? json['effective_from'],
      ),
      calculation: financeText(setup['salary_calculation_type']),
      actualSalary: financeMoney(setup['actual_salary']),
      bankSalary: financeMoney(details['bank_salary']),
      structure: financeText(details['salary_structure_name']),
      grossSalary: financeMoney(gross),
    );
  }
}

class SalarySlipItem {
  final String id;
  final String monthYear;

  const SalarySlipItem({required this.id, required this.monthYear});

  factory SalarySlipItem.fromJson(Map<String, dynamic> json) => SalarySlipItem(
        id: financeText(json['id'], fallback: ''),
        monthYear: financeText(json['month_year'] ?? json['id']),
      );
}

String normalizeTaxRegime(String value) {
  final regime = value.trim().toUpperCase();
  if (regime.startsWith('OLD')) return 'OLD';
  return 'NEW';
}

class TaxDeclarationDetails {
  final String financialYear;
  final String status;
  final String regime;
  final String cutoff;
  final String proofFrom;
  final String proofTo;
  final bool regimeLocked;
  final Map<String, dynamic> items;
  final List<String> proofNames;

  const TaxDeclarationDetails({
    required this.financialYear,
    required this.status,
    required this.regime,
    required this.cutoff,
    required this.proofFrom,
    required this.proofTo,
    required this.regimeLocked,
    required this.items,
    required this.proofNames,
  });

  factory TaxDeclarationDetails.fromJson(Map<String, dynamic> json) {
    final window = json['window'] is Map
        ? Map<String, dynamic>.from(json['window'] as Map)
        : <String, dynamic>{};
    return TaxDeclarationDetails(
      financialYear: financeText(json['financialYear']),
      status: financeText(json['status']),
      regime: financeText(json['regime']),
      cutoff: financeText(window['cutoff']),
      proofFrom: financeText(window['proofFrom']),
      proofTo: financeText(window['proofTo']),
      regimeLocked: window['regimeLocked'] == true,
      items: json['items'] is Map
          ? Map<String, dynamic>.from(json['items'] as Map)
          : <String, dynamic>{},
      proofNames: [
        for (final proof in json['proofs'] as List? ?? const [])
          if (proof is Map)
            financeText(proof['name'], fallback: '')
          else
            financeText(proof, fallback: ''),
      ].where((name) => name.isNotEmpty).toList(),
    );
  }
}

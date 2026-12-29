num _n(dynamic v) => num.tryParse('${v ?? ''}') ?? 0;

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic v) =>
    v is List ? v.whereType<Map>().map(_m).toList() : [];

class TaxMonth {
  TaxMonth.fromJson(Map<String, dynamic> j)
      : label = '${j['label'] ?? ''}',
        status = '${j['status'] ?? ''}',
        tds = _n(j['tds']);

  final String label;
  final String status;
  final num tds;
}

class TaxEarning {
  TaxEarning.fromJson(Map<String, dynamic> j)
      : name = '${j['name'] ?? j['code'] ?? ''}',
        perMonth = j['perMonth'] is List
            ? (j['perMonth'] as List).map(_n).toList()
            : <num>[],
        total = _n(j['total']);

  final String name;
  final List<num> perMonth;
  final num total;
}

class TaxSlab {
  TaxSlab.fromJson(Map<String, dynamic> j)
      : from = _n(j['from']),
        to = j['to'] == null ? null : _n(j['to']),
        rate = _n(j['rate']),
        taxableValue = _n(j['taxableValue']),
        tax = _n(j['tax']);

  final num from;
  final num? to; // null = "and above"
  final num rate;
  final num taxableValue;
  final num tax;
}

class TaxComputation {
  TaxComputation.fromJson(Map<String, dynamic> j)
      : financialYear = '${j['financialYear'] ?? ''}',
        available = j['available'] != false,
        regime = '${j['regime'] ?? 'NEW'}'.toUpperCase(),
        declarationStatus = '${j['declarationStatus'] ?? ''}',
        months = _list(j['months']).map(TaxMonth.fromJson).toList(),
        earnings = _list(j['earnings']).map(TaxEarning.fromJson).toList(),
        totalEarnings = _n(j['totalEarnings']),
        previousEmployerIncome = _n(j['previousEmployerIncome']),
        taxableFromSalary = _n(j['taxableFromSalary']),
        standardDeduction = _n(_m(j['exemptions'])['standardDeduction']),
        hra = _n(_m(j['exemptions'])['hra']),
        chapterVia = _m(
          _m(j['exemptions'])['chapterVia'],
        ).map((k, v) => MapEntry(k, _n(v))),
        taxableAmount = _n(j['taxableAmount']),
        slabs = _list(j['slabs']).map(TaxSlab.fromJson).toList(),
        taxBeforeRebate = _n(j['taxBeforeRebate']),
        rebate = _n(j['rebate']),
        surcharge = _n(j['surcharge']),
        cess = _n(j['cess']),
        totalTax = _n(j['totalTax']),
        taxPaidTillNow = _n(j['taxPaidTillNow']),
        remainingTax = _n(j['remainingTax']),
        rebateLimit = _n(_m(j['rules'])['rebateLimit']),
        cessPercent = _n(_m(j['rules'])['cessPercent']),
        note = '${j['note'] ?? ''}';

  final String financialYear;
  final bool available;
  final String regime;
  final String declarationStatus;
  final List<TaxMonth> months;
  final List<TaxEarning> earnings;
  final num totalEarnings;
  final num previousEmployerIncome;
  final num taxableFromSalary;
  final num standardDeduction;
  final num hra;
  final Map<String, num> chapterVia;
  final num taxableAmount;
  final List<TaxSlab> slabs;
  final num taxBeforeRebate;
  final num rebate;
  final num surcharge;
  final num cess;
  final num totalTax;
  final num taxPaidTillNow;
  final num remainingTax;
  final num rebateLimit;
  final num cessPercent;
  final String note;

  num get totalExemption =>
      standardDeduction + hra + (chapterVia['total'] ?? 0);
}

//declaration model
class DeclarationCategory {
  DeclarationCategory.fromJson(Map<String, dynamic> j)
      : key = '${j['key'] ?? ''}',
        label = '${j['label'] ?? ''}',
        limit = j['limit'] == null ? null : _n(j['limit']),
        count = _n(j['count']).toInt(),
        own = _n(j['own']).toInt(),
        rented = _n(j['rented']).toInt(),
        total = _n(j['total']),
        declared = _n(j['declared']),
        autoApproved = _n(j['autoApproved']),
        accepted = _n(j['accepted']),
        rejected = _n(j['rejected']);

  final String key;
  final String label;
  final num? limit;
  final int count;
  final int own;
  final int rented;
  final num total;
  final num declared;
  final num autoApproved;
  final num accepted;
  final num rejected;
}

class DeclarationScheme {
  DeclarationScheme.fromJson(Map<String, dynamic> j)
      : category = '${j['category'] ?? ''}',
        section = '${j['section'] ?? ''}',
        sectionName = '${j['sectionName'] ?? ''}',
        name = '${j['name'] ?? ''}',
        limit = j['limit'] == null ? null : _n(j['limit']),
        note = '${j['note'] ?? ''}',
        auto = j['auto'] == true,
        entry = j['entry'] is Map ? _m(j['entry']) : null;

  final String category;
  final String section;
  final String sectionName;
  final String name;
  final num? limit;
  final String note;
  final bool auto;
  final Map<String, dynamic>? entry;
}

class DeclarationSummary {
  DeclarationSummary.fromJson(Map<String, dynamic> j)
      : financialYear = '${j['financialYear'] ?? ''}',
        regime = '${j['regime'] ?? 'NEW'}'.toUpperCase(),
        from = '${_m(j['window'])['declarationFrom'] ?? ''}',
        to = '${_m(j['window'])['declarationTo'] ?? ''}',
        cutoffDay = '${_m(j['window'])['monthlyCutoffDay'] ?? ''}',
        proofTo = '${_m(j['window'])['proofTo'] ?? ''}',
        declarationOpen = _m(j['window'])['declarationOpen'] == true,
        proofOpen = _m(j['window'])['proofOpen'] == true,
        categories = _list(
          j['categories'],
        ).map(DeclarationCategory.fromJson).toList(),
        schemes = _list(j['schemes']).map(DeclarationScheme.fromJson).toList();

  final String financialYear;
  final String regime;
  final String from;
  final String to;
  final String cutoffDay;
  final String proofTo;
  final bool declarationOpen;
  final bool proofOpen;
  final List<DeclarationCategory> categories;
  final List<DeclarationScheme> schemes;
}

/// Review list ka item. Abhi API empty aati hai, isliye keys andaaze se hain.
class DeclarationEntry {
  DeclarationEntry.fromJson(Map<String, dynamic> j)
      : employee =
  '${_m(_m(j['employee'])['user'])['name'] ?? _m(j['employee'])['name'] ?? j['employeeName'] ?? ''}',
        employeeCode =
        '${_m(j['employee'])['employeeCode'] ?? j['employeeCode'] ?? ''}',
        section = '${j['section'] ?? _m(j['scheme'])['section'] ?? ''}',
        scheme =
        '${_m(j['scheme'])['name'] ?? j['schemeName'] ?? j['schemeKey'] ?? ''}',
        declared = _n(j['declaredAmount'] ?? j['declared'] ?? j['amount']),
        approved = _n(j['approvedAmount'] ?? j['approved']),
        proofs = j['proofs'] is List ? (j['proofs'] as List).length : 0,
        status = '${j['status'] ?? ''}';

  final String employee;
  final String employeeCode;
  final String section;
  final String scheme;
  final num declared;
  final num approved;
  final int proofs;
  final String status;
}
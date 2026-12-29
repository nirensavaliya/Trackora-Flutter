class FullFinalModel {
  final String status;
  final List<FullFinalLine> lines;
  final double netPayable;
  final int daysWorked;
  final double leaveEncashDays;
  final double noticeShortfallDays;
  final double tds;
  final List<FullFinalLine> other;
  final List<String> blockers;

  FullFinalModel({
    required this.status,
    required this.lines,
    required this.netPayable,
    required this.daysWorked,
    required this.leaveEncashDays,
    required this.noticeShortfallDays,
    required this.tds,
    required this.other,
    required this.blockers,
  });

  static double _num(dynamic value) => (value as num?)?.toDouble() ?? 0;

  static List<FullFinalLine> _lines(dynamic value) => (value as List? ?? [])
      .map((e) => FullFinalLine.fromJson(Map<String, dynamic>.from(e)))
      .toList();

  factory FullFinalModel.fromJson(Map<String, dynamic> json) {
    final inputs = Map<String, dynamic>.from(json['inputs'] ?? {});

    return FullFinalModel(
      status: json['status']?.toString() ?? '',
      lines: _lines(json['lines']),
      netPayable: _num(json['netPayable']),
      daysWorked: _num(inputs['daysWorked']).toInt(),
      leaveEncashDays: _num(inputs['leaveEncashDays']),
      noticeShortfallDays: _num(inputs['noticeShortfallDays']),
      tds: _num(inputs['tds']),
      other: _lines(inputs['other']),
      blockers: (json['blockers'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class FullFinalLine {
  final String label;
  final double amount;

  FullFinalLine({required this.label, required this.amount});

  factory FullFinalLine.fromJson(Map<String, dynamic> json) {
    return FullFinalLine(
      label: json['label']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

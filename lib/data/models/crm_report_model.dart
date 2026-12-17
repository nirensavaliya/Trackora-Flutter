class ReportColumn {
  final String key;
  final String header;
  const ReportColumn({required this.key, required this.header});

  factory ReportColumn.fromJson(Map<String, dynamic> j) => ReportColumn(
    key: (j['key'] ?? '').toString(),
    header: (j['header'] ?? '').toString(),
  );
}

class ReportData {
  final String key;
  final String title;
  final String from;
  final String to;
  final bool usesRange;
  final List<ReportColumn> columns;
  final List<Map<String, dynamic>> rows;

  const ReportData({
    required this.key,
    required this.title,
    required this.from,
    required this.to,
    required this.usesRange,
    required this.columns,
    required this.rows,
  });

  factory ReportData.fromJson(Map<String, dynamic> j) => ReportData(
    key: (j['key'] ?? '').toString(),
    title: (j['title'] ?? '').toString(),
    from: (j['from'] ?? '').toString(),
    to: (j['to'] ?? '').toString(),
    usesRange: j['usesRange'] == true,
    columns: ((j['columns'] ?? []) as List)
        .map((e) => ReportColumn.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    rows: ((j['rows'] ?? []) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList(),
  );
}

/// Dropdown me dikhne wali report. Nayi report add karni ho to
/// ReportProvider.types me ek line add kar do.
class ReportType {
  final String key; // API path: /api/crm/reports/<key>
  final String label;
  final String description;
  const ReportType(this.key, this.label, this.description);
}
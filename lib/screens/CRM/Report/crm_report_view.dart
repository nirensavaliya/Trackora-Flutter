import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/screens/CRM/Report/provider/crm_report_provider.dart';

import '../../../data/models/crm_report_model.dart';
import 'package:trackora/core/constants/App_Font.dart';

// ======================= Styles / helpers =======================
const _kInk = Color(0xFF1F2A30);
const _kMuted = Color(0xFF64748B);
const _kBorder = Color(0xFFE8EEED);

TextStyle _inter(double size, {Color color = _kInk}) => TextStyle(
  fontFamily: FontFamily.poppinsRegular,
  fontSize: size,
  color: color,
);

TextStyle _poppinsBold(double size, {Color color = _kInk}) =>
    TextStyle(fontFamily: FontFamily.poppinsBold, fontSize: size, color: color);

final _inr = NumberFormat.decimalPattern('en_IN'); // 2,11,583

String _money(num v) => '₹${_inr.format(v)}';

String _pct(num v) =>
    v == v.roundToDouble() ? '${v.toInt()}%' : '${v.toStringAsFixed(1)}%';

/// Column key ke hisab se value format hoti hai:
/// value/weighted/amount -> ₹, percent/probability/conversion -> %, baaki number.
String _fmtValue(String key, dynamic v) {
  if (v == null) return '-';
  if (v is! num) return '$v';
  final k = key.toLowerCase();
  if (k.contains('value') || k.contains('weighted') || k.contains('amount')) {
    return _money(v);
  }
  if (k.contains('percent') ||
      k.contains('probability') ||
      k.contains('conversion')) {
    return _pct(v);
  }
  return v == v.roundToDouble() ? _inr.format(v.toInt()) : '$v';
}

bool _isTotalRow(ReportData d, Map<String, dynamic> row) {
  if (d.columns.isEmpty) return false;
  return '${row[d.columns.first.key]}'.toLowerCase().startsWith('total');
}

/// Known stage/result ke liye colour, baaki ke liye app colour.
Color _accent(String title) {
  switch (title.toLowerCase()) {
    case 'new':
    case 'prospecting':
      return const Color(0xFF3B82F6);
    case 'contacted':
    case 'proposal':
      return const Color(0xFFF59E0B);
    case 'qualified':
    case 'negotiation':
      return const Color(0xFF8B5CF6);
    case 'converted':
    case 'won':
      return const Color(0xFF10B981);
    case 'lost':
      return const Color(0xFFEF4444);
  }
  return AppColors.appColor;
}

BoxDecoration get _cardDeco => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: _kBorder),
);

// ======================= Screen =======================
class ReportsView extends StatelessWidget {
  const ReportsView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CrmReportProvider()..getReport(),
      child: const _ReportsBody(),
    );
  }
}

class _ReportsBody extends StatelessWidget {
  const _ReportsBody();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<CrmReportProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Reports',
        showAction: false,
        onTap: () {},
      ),
      body: RefreshIndicator(
        onRefresh: p.getReport,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _Dropdown<ReportType>(
                    value: p.selectedType,
                    items: {for (final t in p.types) t: t.label},
                    onChanged: p.changeType,
                  ),
                ),
                if (p.showPeriod) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _Dropdown<String>(
                      value: p.selectedPeriod,
                      items: p.periods,
                      onChanged: p.changePeriod,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(
              p.selectedType.description,
              style: _inter(12.5, color: _kMuted).copyWith(height: 1.4),
            ),
            const SizedBox(height: 16),
            if (p.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (p.errorMessage != null)
              _ErrorBox(message: p.errorMessage!, onRetry: p.getReport)
            else if (p.reportData != null)
              _ReportList(data: p.reportData!),
          ],
        ),
      ),
    );
  }
}

// ======================= List (sab reports ke liye) =======================
class _ReportList extends StatelessWidget {
  const _ReportList({required this.data});
  final ReportData data;

  @override
  Widget build(BuildContext context) {
    final items = data.rows.where((r) => !_isTotalRow(data, r)).toList();
    Map<String, dynamic>? total;
    for (final r in data.rows) {
      if (_isTotalRow(data, r)) total = r;
    }

    if (data.columns.isEmpty || data.rows.isEmpty) return const _EmptyBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
          child: Row(
            children: [
              Text(
                items.length == 1 ? '1 record' : '${items.length} records',
                style: _poppinsBold(13),
              ),
              const Spacer(),
              if (data.usesRange)
                Text(
                  '${data.from}  →  ${data.to}',
                  style: _inter(11.5, color: _kMuted),
                ),
            ],
          ),
        ),
        Container(
          decoration: _cardDeco,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: _kBorder),
                _ReportRow(columns: data.columns, row: items[i]),
              ],
              if (total != null) ...[
                const Divider(height: 1, color: _kBorder),
                _ReportRow(columns: data.columns, row: total, isTotal: true),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({
    required this.columns,
    required this.row,
    this.isTotal = false,
  });

  final List<ReportColumn> columns;
  final Map<String, dynamic> row;
  final bool isTotal;

  bool _hasValue(dynamic v) =>
      v is num || (v != null && '$v'.trim().isNotEmpty);

  Color? _valueColor(ReportColumn c) {
    final v = row[c.key];
    if (c.key.toLowerCase().contains('overdue') && v is num && v > 0) {
      return const Color(0xFFDC2626);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final title = '${row[columns.first.key] ?? '-'}';
    final color = _accent(title);

    // Header me jitni fields hain sab dikhengi (khali text value chhod kar)
    final fields = columns.skip(1).where((c) => _hasValue(row[c.key])).toList();

    // lambe text (subject, reason...) poori width me, baaki grid me
    final wide = fields.where((c) {
      final v = row[c.key];
      return v is! num && '$v'.length > 14;
    }).toList();
    final narrow = fields.where((c) => !wide.contains(c)).toList();

    final n = narrow.length;
    final perLine = n <= 3 ? n : (n % 3 == 0 ? 3 : 2);
    final lines = <List<ReportColumn>>[];
    for (var i = 0; perLine > 0 && i < n; i += perLine) {
      lines.add(narrow.sublist(i, i + perLine > n ? n : i + perLine));
    }

    return Container(
      color: isTotal ? AppColors.appColor.withValues(alpha: 0.06) : null,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!isTotal) ...[
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    title.isEmpty ? '?' : title[0].toUpperCase(),
                    style: _poppinsBold(15, color: color),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _poppinsBold(isTotal ? 14 : 14.5),
                ),
              ),
            ],
          ),
          for (final line in lines) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < perLine; i++)
                  Expanded(
                    child: i < line.length
                        ? _Metric(
                            label: line[i].header,
                            value: _fmtValue(line[i].key, row[line[i].key]),
                            bold: isTotal,
                            valueColor: _valueColor(line[i]),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ],
          for (final c in wide) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: _Metric(
                label: c.header,
                value: '${row[c.key]}',
                maxLines: 3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
    this.maxLines = 2,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _inter(11.5, color: _kMuted),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: _poppinsBold(bold ? 14 : 13.5, color: valueColor ?? _kInk),
        ),
      ],
    );
  }
}

// ======================= Shared widgets =======================
class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          borderRadius: BorderRadius.circular(12),
          style: _inter(13.5),
          items: items.entries
              .map(
                (e) => DropdownMenuItem<T>(
                  value: e.key,
                  child: Text(e.value, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      alignment: Alignment.center,
      decoration: _cardDeco,
      child: Column(
        children: [
          const Icon(Icons.insights_rounded, color: _kMuted, size: 34),
          const SizedBox(height: 8),
          Text('No data found', style: _inter(13, color: _kMuted)),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDeco,
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _inter(13, color: _kMuted),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

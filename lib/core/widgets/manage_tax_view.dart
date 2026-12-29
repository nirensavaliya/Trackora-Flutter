import 'package:flutter/material.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/App_Font.dart';
import '../../data/models/manage_tax_model.dart';

class TaxComputationView extends StatelessWidget {
  const TaxComputationView({
    super.key,
    required this.data,
    required this.regime,
    required this.loading,
    required this.error,
    required this.onRegimeChanged,
  });

  final TaxComputation? data;
  final String regime;
  final bool loading;
  final String? error;
  final ValueChanged<String> onRegimeChanged;

  TextStyle _text(
      double size, {
        FontWeight weight = FontWeight.w500,
        Color color = AppColors.title,
      }) => TextStyle(
    fontFamily: FontFamily.interFor(weight),
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  // Indian format: 2301600 -> ₹23,01,600
  String _money(num value) {
    final abs = value.abs();
    final parts = abs.toStringAsFixed(abs % 1 == 0 ? 0 : 2).split('.');
    var digits = parts.first;
    if (digits.length > 3) {
      final last = digits.substring(digits.length - 3);
      final rest = digits
          .substring(0, digits.length - 3)
          .replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (_) => ',');
      digits = '$rest,$last';
    }
    final decimals = parts.length > 1 ? '.${parts[1]}' : '';
    return '${value < 0 ? '-' : ''}₹$digits$decimals';
  }

  String _cap(String v) => v.isEmpty
      ? ''
      : '${v[0].toUpperCase()}${v.substring(1).toLowerCase()}';

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _regimeToggle(),
        const SizedBox(height: 12),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (d == null || !d.available)
          _card(
            'IT computation',
            Text(
              error ?? 'Tax computation is not available',
              style: _text(13, color: AppColors.muted),
            ),
          )
        else
          ..._content(d),
      ],
    );
  }

  List<Widget> _content(TaxComputation d) {
    const gap = SizedBox(height: 12);
    return [
      Text(
        'FY ${d.financialYear} · Declaration ${_cap(d.declarationStatus)}',
        style: _text(12, color: AppColors.muted),
      ),
      const SizedBox(height: 8),
      _summary(d),
      gap,
      if (d.earnings.isNotEmpty) ...[_earnings(d), gap],
      _single('Total taxable income from salaries', d.taxableFromSalary),
      gap,
      _exemptions(d),
      gap,
      _single('Total taxable amount', d.taxableAmount),
      gap,
      _slabs(d),
      gap,
      _single(
        'Tax rebate',
        d.rebate,
        hint:
        'Section 87A, when taxable income is not more than ${_money(d.rebateLimit)}',
      ),
      gap,
      _card(
        'Cess & surcharge',
        Column(
          children: [
            _line('Surcharge', _money(d.surcharge)),
            _line('Health & education cess (${d.cessPercent}%)', _money(d.cess)),
          ],
        ),
      ),
      gap,
      _single(
        'Total tax payable',
        d.totalTax,
        hint: 'Tax + cess & surcharge - rebate',
      ),
      gap,
      _single('Tax paid till now', d.taxPaidTillNow),
      gap,
      _single('Remaining tax to be paid', d.remainingTax),
      if (d.months.isNotEmpty) ...[gap, _monthlyTax(d)],
      if (d.note.isNotEmpty) ...[
        gap,
        Text(d.note, style: _text(11, color: AppColors.muted)),
      ],
    ];
  }

  Widget _regimeToggle() {
    Widget item(String label, String value) {
      final selected = regime == value;
      return Expanded(
        child: InkWell(
          onTap: selected || loading ? null : () => onRegimeChanged(value),
          borderRadius: BorderRadius.circular(9),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.appColor : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              label,
              style: _text(
                12,
                weight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.appColor,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          item('Old tax regime', 'OLD'),
          item('New tax regime', 'NEW'),
        ],
      ),
    );
  }

  Widget _summary(TaxComputation d) {
    Widget tile(String label, num value, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.30)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: _text(11, color: AppColors.muted)),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _money(value),
                style: _text(18, weight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );

    Widget pair(Widget a, Widget b) =>
        Row(children: [a, const SizedBox(width: 8), b]);

    return Column(
      children: [
        pair(
          tile('Total taxable amount', d.taxableAmount, const Color(0xFF0369A1)),
          tile('Tax amount', d.taxBeforeRebate, const Color(0xFF5B4BB7)),
        ),
        const SizedBox(height: 8),
        pair(
          tile('Surcharge & cess', d.surcharge + d.cess, const Color(0xFFC2541D)),
          tile('Total tax payable', d.totalTax, const Color(0xFFD6245E)),
        ),
        const SizedBox(height: 8),
        pair(
          tile('Tax paid till now', d.taxPaidTillNow, const Color(0xFF0F8A5F)),
          tile('Remaining tax', d.remainingTax, const Color(0xFFB45309)),
        ),
      ],
    );
  }

  Widget _card(String title, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _text(14, weight: FontWeight.w800)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: _text(
                12,
                weight: bold ? FontWeight.w800 : FontWeight.w500,
                color: bold ? AppColors.title : AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(value, style: _text(13, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _single(String title, num value, {String? hint}) =>
      _card(title, _line(hint ?? title, _money(value)));

  Widget _exemptions(TaxComputation d) {
    const names = {
      'section80C': 'Section 80C',
      'nps': 'NPS',
      'section80D': 'Section 80D',
      'section24b': 'Section 24(b)',
      'lta': 'LTA',
      'other': 'Other',
    };
    return _card(
      'Tax exemption',
      Column(
        children: [
          _line('Standard deduction', _money(d.standardDeduction)),
          if (d.hra != 0) _line('HRA', _money(d.hra)),
          for (final e in names.entries)
            if ((d.chapterVia[e.key] ?? 0) != 0)
              _line(e.value, _money(d.chapterVia[e.key]!)),
          const Divider(height: 1, color: AppColors.border),
          _line('Total tax exemption', _money(d.totalExemption), bold: true),
        ],
      ),
    );
  }

  Widget _slabs(TaxComputation d) {
    TableRow row(List<String> cells, {bool header = false}) => TableRow(
      children: [
        for (var i = 0; i < cells.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            child: Text(
              cells[i],
              textAlign: i == 0 ? TextAlign.left : TextAlign.right,
              style: _text(
                11,
                weight: header ? FontWeight.w800 : FontWeight.w600,
                color: header ? AppColors.muted : AppColors.title,
              ),
            ),
          ),
      ],
    );

    return _card(
      'Tax calculation',
      Column(
        children: [
          Table(
            columnWidths: const {
              0: FlexColumnWidth(1.7),
              1: FlexColumnWidth(0.7),
              2: FlexColumnWidth(1.3),
              3: FlexColumnWidth(1.1),
            },
            border: TableBorder.all(color: AppColors.border),
            children: [
              row(['Slab', 'Tax %', 'Taxable', 'Tax'], header: true),
              for (final s in d.slabs)
                row([
                  s.to == null
                      ? '${_money(s.from)}\nand above'
                      : '${_money(s.from)} -\n${_money(s.to!)}',
                  '${s.rate}%',
                  _money(s.taxableValue),
                  _money(s.tax),
                ]),
            ],
          ),
          _line('Total tax before rebate', _money(d.taxBeforeRebate), bold: true),
        ],
      ),
    );
  }

  // First column stays fixed, remaining columns scroll sideways
  Widget _sideScrollTable({
    required List<String> header,
    required List<List<String>> rows,
  }) {
    Widget cell(String t, double width, {bool head = false, bool left = false}) =>
        Container(
          width: width,
          height: head ? 48 : 46,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: left ? Alignment.centerLeft : Alignment.centerRight,
          decoration: BoxDecoration(
            color: head ? AppColors.scaffoldBg : Colors.white,
            border: const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Text(
            t,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: left ? TextAlign.left : TextAlign.right,
            style: _text(
              11,
              weight: head ? FontWeight.w800 : FontWeight.w600,
              color: head ? AppColors.muted : AppColors.title,
            ),
          ),
        );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            cell(header.first, 110, head: true, left: true),
            for (final r in rows) cell(r.first, 110, left: true),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              children: [
                Row(
                  children: [
                    for (final h in header.skip(1)) cell(h, 92, head: true),
                  ],
                ),
                for (final r in rows)
                  Row(children: [for (final v in r.skip(1)) cell(v, 92)]),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _earnings(TaxComputation d) {
    return _card(
      'Gross earning summary',
      _sideScrollTable(
        header: [
          'Component',
          'Total',
          for (final m in d.months) '${m.label}\n${_cap(m.status)}',
        ],
        rows: [
          for (final e in d.earnings)
            [
              e.name,
              _money(e.total),
              for (var i = 0; i < d.months.length; i++)
                i < e.perMonth.length ? _money(e.perMonth[i]) : '—',
            ],
        ],
      ),
    );
  }

  Widget _monthlyTax(TaxComputation d) {
    return _card(
      'Month-on-month tax deducted',
      _sideScrollTable(
        header: ['Month', for (final m in d.months) m.label],
        rows: [
          ['Monthly tax', for (final m in d.months) _money(m.tds)],
        ],
      ),
    );
  }
}
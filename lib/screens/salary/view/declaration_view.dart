import 'package:flutter/material.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/screens/salary/providers/salary_provider.dart';
import 'package:trackora/screens/salary/view/financial_year_dropdown.dart';

import '../../../data/models/manage_tax_model.dart';

class DeclarationsView extends StatefulWidget {
  const DeclarationsView({
    super.key,
    required this.provider,
    required this.onRegimeChanged,
    required this.footer,
  });

  final SalaryProvider provider;
  final ValueChanged<String> onRegimeChanged;
  final Widget footer;

  @override
  State<DeclarationsView> createState() => _DeclarationsViewState();
}

class _DeclarationsViewState extends State<DeclarationsView> {
  bool _review = false;
  String _category = 'DEDUCTIONS_80C';
  String _query = '';

  SalaryProvider get p => widget.provider;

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

  String _money(num value) {
    var digits = value.abs().round().toString();
    if (digits.length > 3) {
      final last = digits.substring(digits.length - 3);
      final rest = digits
          .substring(0, digits.length - 3)
          .replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (_) => ',');
      digits = '$rest,$last';
    }
    return '${value < 0 ? '-' : ''}₹$digits';
  }

  String _date(String v) {
    final d = DateTime.tryParse(v);
    if (d == null) return '—';
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day.toString().padLeft(2, '0')} ${m[d.month - 1]} ${d.year}';
  }

  BoxDecoration _box({Color border = AppColors.border}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: border),
  );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label),
    selected: selected,
    showCheckmark: false,
    selectedColor: AppColors.appColor,
    backgroundColor: Colors.white,
    side: BorderSide(color: selected ? AppColors.appColor : AppColors.border),
    shape: const StadiumBorder(),
    labelStyle: _text(
      12,
      weight: FontWeight.w700,
      color: selected ? Colors.white : AppColors.title,
    ),
    onSelected: (_) => onTap(),
  );

  Widget _pair(String label, String value, {Color color = AppColors.title}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: _text(12, color: AppColors.muted)),
            ),
            Text(
              value,
              style: _text(13, weight: FontWeight.w800, color: color),
            ),
          ],
        ),
      );

  Widget _badge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: _text(10, weight: FontWeight.w800, color: color),
    ),
  );

  Widget _message(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: _box(),
    child: Text(text, style: _text(13, color: AppColors.muted)),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p.isManager)
          Wrap(
            spacing: 8,
            children: [
              _chip('My declarations', !_review, () {
                setState(() => _review = false);
              }),
              _chip('Review declarations', _review, () {
                setState(() => _review = true);
                p.loadReview();
              }),
            ],
          ),
        const SizedBox(height: 10),
        FinancialYearDropdown(
          value: p.declarationYear,
          onChanged: (fy) => p.changeDeclarationYear(
            fy,
            review: _review && p.isManager,
          ),
        ),
        const SizedBox(height: 10),
        if (_review && p.isManager) ..._reviewList() else ..._mine(),
      ],
    );
  }

  // ---------------- My declarations ----------------

  List<Widget> _mine() {
    final d = p.declarations;
    if (p.isDeclarationLoading) return const [];
    if (d == null) {
      return [_message(p.declarationError ?? 'Declarations unavailable')];
    }

    DeclarationCategory? selected;
    for (final c in d.categories) {
      if (c.key == _category) selected = c;
    }
    selected ??= d.categories.isEmpty ? null : d.categories.first;
    final schemes = d.schemes
        .where((s) => s.category == selected?.key)
        .toList();

    return [
      Text('FY ${d.financialYear}', style: _text(14, weight: FontWeight.w800)),
      const SizedBox(height: 8),
      _regimeToggle(d.regime),
      if (d.regime == 'NEW') ...[
        const SizedBox(height: 8),
        Text(
          'These deductions count only in the old tax regime. You can still keep your declarations here.',
          style: _text(12, color: AppColors.muted),
        ),
      ],
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: _box(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _pair('Declaration window', '${_date(d.from)} – ${_date(d.to)}'),
            _pair('Monthly cutoff', 'Day ${d.cutoffDay}'),
            _pair('Proof submission ends', _date(d.proofTo)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _badge(
                  d.declarationOpen
                      ? 'Declaration open'
                      : 'Declaration closed',
                  d.declarationOpen ? AppColors.appColor : AppColors.danger,
                ),
                _badge(
                  d.proofOpen
                      ? 'Proof submission open'
                      : 'Proof submission closed',
                  d.proofOpen ? AppColors.appColor : AppColors.danger,
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in d.categories)
                _categoryCard(c, c.key == selected?.key),
            ],
          ),
        ),
      ),
      if (selected != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _box(),
          child: Column(
            children: [
              if (selected.limit != null)
                _pair('Max limit', _money(selected.limit!)),
              _pair('Amount declared', _money(selected.declared)),
              _pair(
                'Auto approved amount',
                _money(selected.autoApproved),
                color: const Color(0xFF0284C7),
              ),
              _pair(
                'Amount accepted',
                _money(selected.accepted),
                color: AppColors.appColor,
              ),
              _pair(
                'Amount rejected',
                _money(selected.rejected),
                color: AppColors.danger,
              ),
            ],
          ),
        ),
      ],
      for (final s in schemes) ...[const SizedBox(height: 10), _schemeCard(s)],
      if (schemes.isEmpty) ...[
        const SizedBox(height: 10),
        _message('No entries in this section'),
      ],
      const SizedBox(height: 12),
      widget.footer,
    ];
  }

  Widget _regimeToggle(String regime) {
    Widget item(String label, String value) {
      final on = regime == value;
      return Expanded(
        child: InkWell(
          onTap: on || p.isChangingRegime
              ? null
              : () => widget.onRegimeChanged(value),
          borderRadius: BorderRadius.circular(9),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.appColor : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              label,
              style: _text(
                12,
                weight: FontWeight.w800,
                color: on ? Colors.white : AppColors.appColor,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: _box(),
      child: Row(
        children: [
          item('Old tax regime', 'OLD'),
          item('New tax regime', 'NEW'),
        ],
      ),
    );
  }

  Widget _categoryCard(DeclarationCategory c, bool selected) {
    final sub = c.key == 'HOUSE_PROPERTY'
        ? '${c.own} Own · ${c.rented} Rented'
        : c.key == 'OTHER_SOURCES'
        ? '${c.count} Proofs'
        : '${c.count} Declared';
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () => setState(() => _category = c.key),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 140,
          padding: const EdgeInsets.all(12),
          decoration: _box(
            border: selected ? AppColors.appColor : AppColors.border,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(c.label, style: _text(12, weight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(sub, style: _text(11, color: AppColors.muted)),
              const SizedBox(height: 4),
              Text(_money(c.total), style: _text(14, weight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _schemeCard(DeclarationScheme s) {
    final e = s.entry;
    final declared = e?['declaredAmount'] ?? e?['declared'] ?? e?['amount'];
    final approved = e?['approvedAmount'] ?? e?['approved'];
    final proofs = e?['proofs'];
    final status =
        e?['status']?.toString() ?? (s.auto ? 'From payroll' : 'Not declared');
    String amount(dynamic v) {
      final n = num.tryParse('${v ?? ''}');
      return n == null ? '—' : _money(n);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(s.name, style: _text(13, weight: FontWeight.w800)),
              ),
              const SizedBox(width: 8),
              _badge(status, const Color(0xFF8A6A3D)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${s.section} · ${s.sectionName}',
            style: _text(11, color: AppColors.muted),
          ),
          if (s.note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(s.note, style: _text(11, color: AppColors.muted)),
          ],
          const Divider(height: 18, color: AppColors.border),
          _pair('Max limit', s.limit == null ? '—' : _money(s.limit!)),
          _pair('Declared', amount(declared)),
          _pair('Approved', amount(approved)),
          _pair('Proofs', proofs is List ? '${proofs.length}' : '—'),
        ],
      ),
    );
  }

  // ---------------- Review declarations ----------------

  List<Widget> _reviewList() {
    final q = _query.trim().toLowerCase();
    final items = p.reviewItems.where((e) {
      return q.isEmpty ||
          e.employee.toLowerCase().contains(q) ||
          e.employeeCode.toLowerCase().contains(q);
    }).toList();

    return [
      TextFormField(
        initialValue: _query,
        onChanged: (v) => setState(() => _query = v),
        style: _text(13),
        decoration: InputDecoration(
          hintText: 'Search name or employee code',
          prefixIcon: const Icon(Icons.search, size: 20),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.appColor),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final s in const ['DECLARED', 'APPROVED', 'REJECTED'])
            _chip(
              '${s[0]}${s.substring(1).toLowerCase()}',
              p.reviewStatus == s,
                  () => p.loadReview(status: s),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (p.reviewError != null) _message(p.reviewError!),
      if (!p.isReviewLoading && p.reviewError == null && items.isEmpty)
        _message('No declarations found'),
      for (final e in items)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: _box(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${e.employee} ${e.employeeCode}'.trim(),
                      style: _text(13, weight: FontWeight.w800),
                    ),
                  ),
                  _badge(e.status, AppColors.appColor),
                ],
              ),
              const SizedBox(height: 6),
              _pair('Section', e.section),
              _pair('Scheme', e.scheme),
              _pair('Declared', _money(e.declared)),
              _pair('Approved', _money(e.approved)),
              _pair('Proofs', '${e.proofs}'),
            ],
          ),
        ),
      if (!p.isReviewLoading && p.reviewItems.length < p.reviewTotal)
        TextButton(
          onPressed: () => p.loadReview(more: true),
          child: const Text('Load more'),
        ),
    ];
  }
}
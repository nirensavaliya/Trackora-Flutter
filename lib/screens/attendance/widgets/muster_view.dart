// lib/screens/attendance/widgets/muster_view.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/attendance_model.dart';
import 'package:trackora/data/models/muster_model.dart';
import 'package:trackora/screens/attendance/Provider/muster_provider.dart';

const _border = Color(0xFFE8EEED);
const _title = Color(0xFF1F2A30);
const _muted = Color(0xFF6B7280);
const _mint = Color(0xFFE8F3F1);
const _lateColor = Color(0xFFB45309);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

TextStyle _text(double size,
    {FontWeight weight = FontWeight.w500, Color color = _title}) =>
    GoogleFonts.manrope(fontSize: size, fontWeight: weight, color: color);

({String label, Color color}) _status(String code) => switch (code) {
  'P' => (label: 'Present', color: const Color(0xFF16A37F)),
  'A' => (label: 'Absent', color: const Color(0xFFDC2626)),
  'HD' => (label: 'Half day', color: const Color(0xFFF08A24)),
  'L' => (label: 'Leave', color: const Color(0xFF3B82F6)),
  'WO' => (label: 'Weekly off', color: const Color(0xFF64748B)),
  'H' => (label: 'Holiday', color: const Color(0xFF8B5CF6)),
  'OD' => (label: 'On duty', color: const Color(0xFF0D9488)),
  'WFH' => (label: 'WFH', color: const Color(0xFF0891B2)),
  'MP' => (label: 'Missed punch', color: const Color(0xFFCA8A04)),
  _ => (label: 'Not marked', color: const Color(0xFF9CA3AF)),
};

BoxDecoration _card() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: _border),
);

class MusterView extends StatefulWidget {
  const MusterView({super.key, this.header, this.onRefresh});

  /// HR ke liye punch card
  final Widget? header;
  final Future<void> Function()? onRefresh;

  @override
  State<MusterView> createState() => _MusterViewState();
}

class _MusterViewState extends State<MusterView> {
  bool _monthView = false;
  String? _openId;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = context.read<MusterProvider>();
    _searchController.text = provider.search;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.refresh();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<MusterProvider>().refresh(),
      if (widget.onRefresh != null) widget.onRefresh!(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MusterProvider>();
    final items = p.items;

    return Stack(
      children: [
        RefreshIndicator(
          color: AppColors.appColor,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (widget.header != null) widget.header!,
                    _searchRow(p),
                    const SizedBox(height: 12),
                    _periodRow(p),
                    const SizedBox(height: 12),
                    if (!_monthView) ...[
                      _countRow(p),
                      const SizedBox(height: 12),
                    ],
                    if (p.locked) ...[
                      Text('🔒 This month is locked',
                          style: _text(12, color: _lateColor)),
                      const SizedBox(height: 10),
                    ],
                  ]),
                ),
              ),
              if (items.isEmpty && !p.isLoading)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Text(p.errorMessage ?? 'No attendance found',
                            textAlign: TextAlign.center,
                            style: _text(13, color: _muted)),
                        if (p.errorMessage != null)
                          TextButton(
                              onPressed: p.refresh, child: const Text('Retry')),
                      ],
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (_, i) => _monthView
                        ? _monthCard(p, items[i])
                        : _dayCard(p, items[i]),
                    childCount: items.length,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (p.isLoading) const AppLoaderOverlay(),
      ],
    );
  }

  Widget _searchRow(MusterProvider p) {
    final filtered = p.branchId != null || p.departmentId != null;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _border),
    );

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: p.setSearch,
            style: _text(13),
            decoration: InputDecoration(
              hintText: 'Search name or code',
              prefixIcon: const Icon(Icons.search, size: 18),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
              border: inputBorder,
              enabledBorder: inputBorder,
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: filtered ? AppColors.appColor : Colors.white,
            foregroundColor: filtered ? Colors.white : _muted,
          ),
          onPressed: () => _openFilters(p),
          icon: const Icon(Icons.tune_rounded, size: 20),
        ),
        const SizedBox(width: 4),
        _toggle(),
      ],
    );
  }

  Widget _toggle() {
    Widget button(IconData icon, bool month) => GestureDetector(
      onTap: () => setState(() => _monthView = month),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: _monthView == month ? _mint : Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon,
            size: 16,
            color: _monthView == month ? AppColors.appColor : _muted),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: _card(),
      child: Row(
        children: [
          button(Icons.view_agenda_outlined, false),
          button(Icons.calendar_today_outlined, true),
        ],
      ),
    );
  }

  /// Day view me date, month view me month
  Widget _periodRow(MusterProvider p) {
    final d = p.selectedDate;
    final last = DateTime(p.month.year, p.month.month + 1, 0).day;
    final label = _monthView
        ? '${_months[p.month.month - 1]} ${p.month.year}'
        : '${d.day} ${_months[d.month - 1]} ${d.year}';

    void step(int value) {
      if (_monthView) {
        p.changeMonth(value);
        return;
      }
      final next = DateTime(d.year, d.month, d.day + value);
      if (next.month == p.month.month) p.selectDate(next);
    }

    return Container(
      decoration: _card(),
      child: Row(
        children: [
          IconButton(
              onPressed: () => step(-1), icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: InkWell(
              onTap: _monthView
                  ? null
                  : () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: d,
                  firstDate: p.month,
                  lastDate: DateTime(p.month.year, p.month.month, last),
                );
                if (picked != null) p.selectDate(picked);
              },
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: _text(14, weight: FontWeight.w700)),
            ),
          ),
          IconButton(
              onPressed: () => step(1), icon: const Icon(Icons.chevron_right)),
          if (!_monthView) ...[
            // Day view se month badalne ke liye
            IconButton(
                tooltip: 'Previous month',
                onPressed: () => p.changeMonth(-1),
                icon: const Icon(Icons.keyboard_double_arrow_left, size: 18)),
            IconButton(
                tooltip: 'Next month',
                onPressed: () => p.changeMonth(1),
                icon: const Icon(Icons.keyboard_double_arrow_right, size: 18)),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child:
    Text(label, style: _text(12, weight: FontWeight.w700, color: color)),
  );

  Widget _countRow(MusterProvider p) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip('Total: ${p.items.length}', _title),
          _chip('${p.countCode('P')} Present', _status('P').color),
          _chip('${p.lateCount} Late', _lateColor),
          _chip('${p.countCode('A')} Absent', _status('A').color),
          _chip('${p.countCode('L')} Leave', _status('L').color),
          for (final code in ['HD', 'MP', 'OD', 'WFH', 'WO', 'H', ''])
            if (p.countCode(code) > 0)
              _chip('${p.countCode(code)} ${_status(code).label}',
                  _status(code).color),
        ],
      ),
    );
  }

  Widget _person(MusterEmployee e, {String? role}) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: _mint, borderRadius: BorderRadius.circular(10)),
          child: Text(e.name.isEmpty ? '?' : e.name[0].toUpperCase(),
              style: _text(13,
                  weight: FontWeight.w700, color: AppColors.appColor)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(role == null || role.isEmpty ? e.name : '${e.name} · $role',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(14, weight: FontWeight.w700)),
              Text('${e.employeeCode} · ${e.departmentName ?? '-'}',
                  style: _text(11, color: _muted)),
            ],
          ),
        ),
      ],
    );
  }

  String _clock(DateTime? time) {
    if (time == null) return '—';
    final t = time.toLocal();
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$hour:${t.minute.toString().padLeft(2, '0')} '
        '${t.hour >= 12 ? 'PM' : 'AM'}';
  }

  Widget _dayCard(MusterProvider p, MusterEmployee e) {
    final day = e.days[p.selectedKey];
    final status = _status(day?.code ?? '');
    final AttendanceModel? punch = p.punches[e.employeeCode];
    final source = punch?.punchSource ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: _card(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _person(e,
                    role: punch?.employee?.user?.role?.toUpperCase()),
              ),
              _chip(status.label, status.color),
            ],
          ),
          const Divider(height: 20, color: _border),
          Row(
            children: [
              Text('IN  ${_clock(punch?.checkInAt)}',
                  style: _text(12, weight: FontWeight.w700)),
              const SizedBox(width: 18),
              Text('OUT  ${_clock(punch?.checkOutAt)}',
                  style: _text(12, weight: FontWeight.w700)),
              const Spacer(),
              if (source.isNotEmpty) Text(source, style: _text(10, color: _muted)),
            ],
          ),
          if (day != null && (day.isLateMark || day.isManuallyEdited))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  [
                    if (day.isLateMark)
                      'Late by ${day.lateByMinutes ~/ 60}h ${day.lateByMinutes % 60}m',
                    if (day.isManuallyEdited) 'Edited / regularized',
                  ].join(' · '),
                  style: _text(11, color: _lateColor),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _monthCard(MusterProvider p, MusterEmployee e) {
    final open = _openId == e.id;

    return GestureDetector(
      onTap: () => setState(() => _openId = open ? null : e.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: _card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _person(e)),
                Icon(open ? Icons.expand_less : Icons.expand_more,
                    color: _muted),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final t in [
                  ('P', 'present', 'P'),
                  ('A', 'absent', 'A'),
                  ('HD', 'halfDays', 'HD'),
                  ('L', 'leave', 'L'),
                  ('WO', 'weeklyOffs', 'WO'),
                  ('H', 'holidays', 'H'),
                ])
                  Text('${t.$1} ${e.total(t.$2)}',
                      style: _text(12,
                          weight: FontWeight.w700, color: _status(t.$3).color)),
                Text('Late ${e.total('lateCount')}',
                    style: _text(12,
                        weight: FontWeight.w700, color: _lateColor)),
              ],
            ),
            if (open) ...[
              const SizedBox(height: 6),
              Text(
                'Payable ${e.total('payableDays')} · LOP ${e.total('lopDays')}'
                    ' · OT ${e.total('otHours')}h',
                style: _text(11, color: _muted),
              ),
              const SizedBox(height: 10),
              _calendar(p, e),
            ],
          ],
        ),
      ),
    );
  }

  Widget _calendar(MusterProvider p, MusterEmployee e) {
    final blanks = p.month.weekday - 1; // Monday se start
    final total = DateTime(p.month.year, p.month.month + 1, 0).day;

    return Column(
      children: [
        Row(
          children: [
            for (final w in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(child: Text(w, style: _text(10, color: _muted))),
              ),
          ],
        ),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          padding: const EdgeInsets.only(top: 6),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < blanks; i++) const SizedBox(),
            for (var n = 1; n <= total; n++)
              _cell(p, e, DateTime(p.month.year, p.month.month, n)),
          ],
        ),
      ],
    );
  }

  Widget _cell(MusterProvider p, MusterEmployee e, DateTime date) {
    final day = e.days[p.dateKey(date)];
    final code = day?.code ?? '';
    final color = _status(code).color;

    return GestureDetector(
      // Date par tap karte hi us din ka IN/OUT khulega
      onTap: () {
        p.selectDate(date);
        setState(() => _monthView = false);
      },
      child: Container(
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: day?.isLateMark == true
              ? Border.all(color: _lateColor, width: 1.5)
              : null,
        ),
        child: Text(
          '${date.day}\n${code.isEmpty ? '·' : code}',
          textAlign: TextAlign.center,
          style: _text(10, weight: FontWeight.w700, color: color),
        ),
      ),
    );
  }

  void _openFilters(MusterProvider p) {
    var branch = p.branchId;
    var department = p.departmentId;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(
        builder: (_, setSheet) {
          Widget dropdown(String label, Map<String, String> options,
              String? value, ValueChanged<String?> onChanged) =>
              DropdownButtonFormField<String>(
                key: ValueKey('$label-$value'),
                initialValue: value,
                isExpanded: true,
                decoration: InputDecoration(labelText: label),
                items: [
                  DropdownMenuItem<String>(
                      value: null, child: Text('All ${label.toLowerCase()}')),
                  for (final o in options.entries)
                    DropdownMenuItem(value: o.key, child: Text(o.value)),
                ],
                onChanged: onChanged,
              );

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  dropdown('Branches', p.branches, branch,
                          (v) => setSheet(() => branch = v)),
                  const SizedBox(height: 12),
                  dropdown('Departments', p.departments, department,
                          (v) => setSheet(() => department = v)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setSheet(() {
                            branch = null;
                            department = null;
                          }),
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.appColor,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            p.setFilters(
                                branch: branch, department: department);
                            Navigator.pop(sheetContext);
                          },
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
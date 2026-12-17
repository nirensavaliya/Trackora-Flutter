// lib/screens/attendance/widgets/roster_view.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/roster_model.dart';
import 'package:trackora/screens/attendance/Provider/roster_provider.dart';

const _border = Color(0xFFE8EEED);
const _title = Color(0xFF1F2A30);
const _muted = Color(0xFF6B7280);
const _mint = Color(0xFFE8F3F1);
const _offColor = Color(0xFF64748B);
const _holidayColor = Color(0xFF8B5CF6);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

TextStyle _text(double size,
    {FontWeight weight = FontWeight.w500, Color color = _title}) =>
    GoogleFonts.manrope(fontSize: size, fontWeight: weight, color: color);

BoxDecoration _card() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: _border),
);

/// "#00665e" -> Color
Color _hex(String value) {
  final parsed = int.tryParse(value.replaceFirst('#', ''), radix: 16);
  return parsed == null ? AppColors.appColor : Color(0xFF000000 | parsed);
}

({String code, Color color}) _style(RosterCell? c) {
  if (c == null) return (code: '·', color: _offColor);
  if (c.holiday != null) return (code: 'H', color: _holidayColor);
  if (c.isWeeklyOff) return (code: 'WO', color: _offColor);
  if (c.shiftCode.isEmpty) return (code: '·', color: _offColor);
  return (code: c.shiftCode, color: _hex(c.colour));
}

class RosterView extends StatefulWidget {
  const RosterView({super.key});

  @override
  State<RosterView> createState() => _RosterViewState();
}

class _RosterViewState extends State<RosterView> {
  bool _monthView = false;
  String? _openId;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = context.read<RosterProvider>();
    _searchController.text = provider.search;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RosterProvider>();
    final items = p.items;

    return Stack(
      children: [
        RefreshIndicator(
          color: AppColors.appColor,
          onRefresh: p.load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _searchRow(p),
                    const SizedBox(height: 12),
                    _periodRow(p),
                    const SizedBox(height: 12),
                    _legend(p),
                    const SizedBox(height: 12),
                  ]),
                ),
              ),
              if (items.isEmpty && !p.isLoading)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Text(p.errorMessage ?? 'No roster found',
                            textAlign: TextAlign.center,
                            style: _text(13, color: _muted)),
                        if (p.errorMessage != null)
                          TextButton(
                              onPressed: p.load, child: const Text('Retry')),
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

  Widget _searchRow(RosterProvider p) {
    final filtered = p.branchId != null || p.departmentId != null;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _border),
    );

    Widget toggle(IconData icon, bool month) => GestureDetector(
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
        Container(
          padding: const EdgeInsets.all(3),
          decoration: _card(),
          child: Row(
            children: [
              toggle(Icons.view_agenda_outlined, false),
              toggle(Icons.calendar_today_outlined, true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _periodRow(RosterProvider p) {
    final d = p.selectedDate;
    final last = DateTime(p.month.year, p.month.month + 1, 0);
    final label = _monthView
        ? '${_months[p.month.month - 1]} ${p.month.year}'
        : '${d.day} ${_months[d.month - 1]} ${d.year}';

    // Day view me din, month view me mahina badlega
    void step(int value) {
      if (_monthView) {
        p.changeMonth(value);
        return;
      }
      final next = DateTime(d.year, d.month, d.day + value);
      if (next.month == p.month.month) {
        p.selectDate(next);
      } else {
        p.changeMonth(value);
      }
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
                  lastDate: last,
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

  /// Shift ke naam aur timing; day view me count bhi
  Widget _legend(RosterProvider p) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final s in p.shifts)
            _chip(
              '${s.code}  ${s.startTime}-${s.endTime}'
                  '${_monthView ? '' : '  (${p.shiftCount(s.id)})'}',
              _hex(s.colour),
            ),
          _chip(
              _monthView ? 'WO Weekly off' : 'WO (${p.weeklyOffCount})',
              _offColor),
          _chip(_monthView ? 'H Holiday' : 'H (${p.holidayCount})',
              _holidayColor),
        ],
      ),
    );
  }

  Widget _person(RosterEmployee e) {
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
              Text(e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(14, weight: FontWeight.w700)),
              Text('${e.employeeCode} · ${e.branchName ?? '-'}',
                  style: _text(11, color: _muted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dayCard(RosterProvider p, RosterEmployee e) {
    final cell = e.cells[p.selectedKey];
    final style = _style(cell);
    final shift = p.shiftById(cell?.shiftId);

    var detail = 'No shift';
    if (cell?.holiday != null) {
      detail = 'Holiday: ${cell!.holiday}';
    } else if (cell?.isWeeklyOff == true) {
      detail = 'Weekly off';
    } else if (shift != null) {
      detail = '${shift.name} · ${shift.startTime} - ${shift.endTime}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: _card(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _person(e)),
              _chip(style.code, style.color),
            ],
          ),
          const Divider(height: 20, color: _border),
          Row(
            children: [
              Expanded(
                child: Text(detail, style: _text(12, weight: FontWeight.w700)),
              ),
              if (cell != null &&
                  cell.source.isNotEmpty &&
                  cell.source != 'DEFAULT')
                Text(cell.source, style: _text(10, color: _muted)),
              if (cell?.locked == true)
                const Icon(Icons.lock_outline, size: 14, color: _muted),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthCard(RosterProvider p, RosterEmployee e) {
    final open = _openId == e.id;
    final cells = e.cells.values;
    final off = cells.where((c) => c.isWeeklyOff && c.holiday == null).length;
    final holidays = cells.where((c) => c.holiday != null).length;
    final working = cells
        .where((c) =>
    !c.isWeeklyOff && c.holiday == null && c.shiftCode.isNotEmpty)
        .length;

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
            const SizedBox(height: 8),
            Text('Working $working · Weekly off $off · Holiday $holidays',
                style: _text(12, color: _muted)),
            if (open) ...[
              const SizedBox(height: 10),
              _calendar(p, e),
            ],
          ],
        ),
      ),
    );
  }

  Widget _calendar(RosterProvider p, RosterEmployee e) {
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
              _calendarCell(p, e, DateTime(p.month.year, p.month.month, n)),
          ],
        ),
      ],
    );
  }

  Widget _calendarCell(RosterProvider p, RosterEmployee e, DateTime date) {
    final style = _style(e.cells[p.dateKey(date)]);

    return GestureDetector(
      onTap: () {
        p.selectDate(date);
        setState(() => _monthView = false);
      },
      child: Container(
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: style.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '${date.day}\n${style.code}',
          maxLines: 2,
          textAlign: TextAlign.center,
          style: _text(9, weight: FontWeight.w700, color: style.color),
        ),
      ),
    );
  }

  void _openFilters(RosterProvider p) {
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
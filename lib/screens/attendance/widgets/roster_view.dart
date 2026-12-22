// lib/screens/attendance/widgets/roster_view.dart

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/roster_model.dart';
import 'package:trackora/screens/attendance/Provider/roster_provider.dart';



const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

TextStyle _text(double size,
        {FontWeight weight = FontWeight.w500, Color color = AppColors.title}) =>
    GoogleFonts.manrope(fontSize: size, fontWeight: weight, color: color);

BoxDecoration _card() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    );

/// "#00665e" -> Color
Color _hex(String value) {
  final parsed = int.tryParse(value.replaceFirst('#', ''), radix: 16);
  return parsed == null ? AppColors.appColor : Color(0xFF000000 | parsed);
}

enum _PaintTool { none, shift, weeklyOff, assignment }

class _Draft {
  const _Draft.shift(this.shiftId, this.code, this.colour)
      : weeklyOff = false,
        assignment = false;

  const _Draft.weeklyOff()
      : shiftId = null,
        code = 'WO',
        colour = '',
        weeklyOff = true,
        assignment = false;

  const _Draft.assignment()
      : shiftId = null,
        code = '',
        colour = '',
        weeklyOff = false,
        assignment = true;

  final String? shiftId;
  final String code;
  final String colour;
  final bool weeklyOff;
  final bool assignment;
}

({String code, Color color}) _style(RosterCell? c) {
  if (c == null) return (code: '·', color: AppColors.offColor);
  if (c.holiday != null) return (code: 'H', color: AppColors.holidayColor);
  if (c.isWeeklyOff) return (code: 'WO', color: AppColors.offColor);
  if (c.shiftCode.isEmpty) return (code: '·', color: AppColors.offColor);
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
  final _drafts = <String, _Draft>{};
  final _saved = <String, _Draft>{};

  _PaintTool _tool = _PaintTool.none;
  String? _shiftId;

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

  String _key(String employeeId, String date) => '$employeeId|$date';

  List<Map<String, dynamic>> _entries() {
    final entries = <Map<String, dynamic>>[];
    for (final item in _drafts.entries) {
      final split = item.key.split('|');
      if (split.length != 2) continue;
      final employeeId = split[0];
      final date = split[1];
      final draft = item.value;

      if (draft.weeklyOff) {
        entries.add({
          'employeeId': employeeId,
          'date': date,
          'isWeeklyOff': true,
        });
      } else if (draft.assignment) {
        entries.add({
          'employeeId': employeeId,
          'date': date,
          'shiftId': null,
          'isWeeklyOff': false,
        });
      } else if (draft.shiftId != null && draft.shiftId != 'GEN') {
        entries.add({
          'employeeId': employeeId,
          'date': date,
          'shiftId': draft.shiftId,
          'isWeeklyOff': false,
        });
      }
    }
    return entries;
  }

  Future<void> _save() async {
    final entries = _entries();
    if (entries.isEmpty) {
      Fluttertoast.showToast(msg: 'No roster changes to save');
      return;
    }
    if (entries.length != _drafts.length) {
      Fluttertoast.showToast(msg: 'Some changes could not be saved');
      return;
    }

    final provider = context.read<RosterProvider>();
    final ok = await provider.saveEntries(entries);
    if (!mounted) return;

    if (!ok) {
      Fluttertoast.showToast(
        msg: provider.errorMessage ?? 'Unable to save roster',
      );
      return;
    }

    setState(() {
      _drafts.clear();
      _saved.clear();
    });
    final saved = provider.lastSaved;
    Fluttertoast.showToast(
      msg: saved == 1 ? '1 change saved' : '$saved changes saved',
    );
  }

  _Draft? _paintOf(String key) => _drafts[key] ?? _saved[key];

  List<ShiftModel> _shifts(RosterProvider p) {
    if (p.shifts.isNotEmpty) return p.shifts;
    return const [
      ShiftModel(
        id: 'GEN',
        name: 'General',
        code: 'GEN',
        startTime: '',
        endTime: '',
        colour: '#38847C',
        breakMinutes: 0,
        graceInMinutes: 0,
        isNightShift: false,
      ),
    ];
  }

  ShiftModel? _selectedShift(RosterProvider p) {
    for (final shift in _shifts(p)) {
      if (shift.id == _shiftId) return shift;
    }
    return null;
  }

  bool _sameAsCell(_Draft draft, RosterCell? cell) {
    if (cell == null) return false;
    if (draft.assignment) return false;
    if (draft.weeklyOff) {
      return cell.isWeeklyOff && cell.holiday == null;
    }
    return !cell.isWeeklyOff &&
        cell.holiday == null &&
        cell.shiftId == draft.shiftId;
  }

  bool _draftEquals(_Draft a, _Draft b) {
    if (a.assignment || b.assignment) return a.assignment && b.assignment;
    if (a.weeklyOff || b.weeklyOff) return a.weeklyOff && b.weeklyOff;
    return a.shiftId == b.shiftId;
  }

  void _paint(RosterEmployee employee, String date, RosterCell? cell) {
    if (cell?.locked == true) {
      Fluttertoast.showToast(msg: 'This day is locked');
      return;
    }
    if (_tool == _PaintTool.none) {
      Fluttertoast.showToast(msg: 'Pick GEN, Weekly off, or Use assignment');
      return;
    }

    final key = _key(employee.id, date);
    final next = switch (_tool) {
      _PaintTool.shift => () {
          final shift = _selectedShift(context.read<RosterProvider>());
          if (shift == null) return null;
          return _Draft.shift(shift.id, shift.code, shift.colour);
        }(),
      _PaintTool.weeklyOff => const _Draft.weeklyOff(),
      _PaintTool.assignment => const _Draft.assignment(),
      _PaintTool.none => null,
    };
    if (next == null) return;

    final saved = _saved[key];
    final unchanged = saved != null
        ? _draftEquals(next, saved)
        : _sameAsCell(next, cell);

    setState(() {
      // GEN click always keeps the day marked so the border stays visible.
      if (_tool == _PaintTool.shift || !unchanged) {
        _drafts[key] = next;
      } else {
        _drafts.remove(key);
      }
    });
  }

  ({String code, Color color, bool assignment, bool changed}) _shown(
    RosterEmployee employee,
    String date,
    RosterCell? cell,
  ) {
    final key = _key(employee.id, date);
    final draft = _paintOf(key);
    final original = _style(cell);
    if (draft == null) {
      return (
        code: original.code,
        color: original.color,
        assignment: false,
        changed: false,
      );
    }
    if (draft.assignment) {
      return (
        code: '',
        color: AppColors.changeBorder,
        assignment: true,
        changed: _drafts.containsKey(key),
      );
    }
    if (draft.weeklyOff) {
      return (
        code: 'WO',
        color: AppColors.offColor,
        assignment: false,
        changed: _drafts.containsKey(key),
      );
    }
    return (
      code: draft.code,
      color: _hex(draft.colour),
      assignment: false,
      changed: _drafts.containsKey(key),
    );
  }

  String _detail(RosterProvider p, RosterCell? cell, _Draft? draft) {
    if (draft?.assignment == true) return 'Use assignment';
    if (draft?.weeklyOff == true) return 'Weekly off';
    if (draft != null) {
      final shift = p.shiftById(draft.shiftId);
      if (shift != null) {
        return '${shift.name} · ${shift.startTime} - ${shift.endTime}';
      }
      return draft.code;
    }
    if (cell?.holiday != null) return 'Holiday: ${cell!.holiday}';
    if (cell?.isWeeklyOff == true) return 'Weekly off';
    final shift = p.shiftById(cell?.shiftId);
    if (shift != null) {
      return '${shift.name} · ${shift.startTime} - ${shift.endTime}';
    }
    return 'No shift';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RosterProvider>();
    final items = p.items;

    return Stack(
      children: [
        RefreshIndicator(
          color: AppColors.appColor,
          onRefresh: () async {
            setState(() {
              _drafts.clear();
              _saved.clear();
            });
            await p.load();
          },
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
                    _toolBar(p),
                    if (_drafts.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _changeBar(),
                    ],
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
                            style: _text(13, color: AppColors.muted)),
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
        if (p.isLoading || p.isSaving) const AppLoaderOverlay(),
      ],
    );
  }

  Widget _searchRow(RosterProvider p) {
    final filtered = p.branchId != null || p.departmentId != null;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    );

    Widget toggle(IconData icon, bool month) => GestureDetector(
          onTap: () => setState(() => _monthView = month),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _monthView == month ? AppColors.mint : Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon,
                size: 16,
                color: _monthView == month ? AppColors.appColor : AppColors.muted),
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
            foregroundColor: filtered ? Colors.white : AppColors.muted,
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

    void step(int value) {
      if (_monthView) {
        setState(() {
          _drafts.clear();
          _saved.clear();
        });
        p.changeMonth(value);
        return;
      }
      final next = DateTime(d.year, d.month, d.day + value);
      if (next.month == p.month.month) {
        p.selectDate(next);
      } else {
        setState(() {
          _drafts.clear();
          _saved.clear();
        });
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

  Widget _toolBar(RosterProvider p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pick one, then tap a day', style: _text(12, color: AppColors.muted)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final shift in _shifts(p)) ...[
                  _shiftChip(shift),
                  const SizedBox(width: 8),
                ],
                _weeklyOffChip(),
                const SizedBox(width: 8),
                _assignmentChip(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _shiftChip(ShiftModel shift) {
    final selected = _tool == _PaintTool.shift && _shiftId == shift.id;
    final color = _hex(shift.colour);

    return GestureDetector(
      onTap: () => setState(() {
        _tool = _PaintTool.shift;
        _shiftId = shift.id;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.genFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.25),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(shift.code,
                style: _text(12, weight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _weeklyOffChip() {
    final selected = _tool == _PaintTool.weeklyOff;
    return GestureDetector(
      onTap: () => setState(() => _tool = _PaintTool.weeklyOff),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.woFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.offColor : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Text('WO',
                style: _text(12, weight: FontWeight.w800, color: AppColors.offColor)),
            const SizedBox(width: 6),
            Text('Weekly off', style: _text(12, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }

  Widget _assignmentChip() {
    final selected = _tool == _PaintTool.assignment;
    return GestureDetector(
      onTap: () => setState(() => _tool = _PaintTool.assignment),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.appColor : const Color(0xFFB7D4D0),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.replay_rounded, size: 15, color: AppColors.appColor),
            const SizedBox(width: 6),
            Text('Use assignment',
                style: _text(12,
                    weight: FontWeight.w700, color: AppColors.appColor)),
          ],
        ),
      ),
    );
  }

  Widget _changeBar() {
    final count = _drafts.length;
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: context.watch<RosterProvider>().isSaving ? null : _save,
            child: Text(count == 1 ? 'Save 1 change' : 'Save $count changes',
                style: _text(13, weight: FontWeight.w800, color: Colors.white)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.title,
              side:  BorderSide(color: AppColors.primaryColor),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => setState(_drafts.clear),
            child: Text('Discard', style: _text(13, weight: FontWeight.w700)),
          ),
        ),
      ],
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
          _chip(_monthView ? 'WO Weekly off' : 'WO (${p.weeklyOffCount})',
              AppColors.offColor),
          _chip(_monthView ? 'H Holiday' : 'H (${p.holidayCount})',
              AppColors.holidayColor),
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
              color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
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
                  style: _text(11, color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusMark({
    required String code,
    required Color color,
    required bool assignment,
    required bool changed,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: assignment
            ? const Color(0xFFFFF7ED)
            : color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: changed ? AppColors.changeBorder : color.withValues(alpha: 0.3),
          width: changed ? 1.6 : 1,
        ),
      ),
      child: assignment
          ? const Icon(Icons.replay_rounded, size: 16, color: AppColors.changeBorder)
          : Text(code, style: _text(12, weight: FontWeight.w700, color: color)),
    );
  }

  Widget _dayCard(RosterProvider p, RosterEmployee e) {
    final cell = e.cells[p.selectedKey];
    final shown = _shown(e, p.selectedKey, cell);
    final draft = _paintOf(_key(e.id, p.selectedKey));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: _card(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _person(e)),
              GestureDetector(
                onTap: () => _paint(e, p.selectedKey, cell),
                child: _statusMark(
                  code: shown.code,
                  color: shown.color,
                  assignment: shown.assignment,
                  changed: shown.changed,
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.border),
          Row(
            children: [
              Expanded(
                child: Text(_detail(p, cell, draft),
                    style: _text(12, weight: FontWeight.w700)),
              ),
              if (cell != null &&
                  cell.source.isNotEmpty &&
                  cell.source != 'DEFAULT')
                Text(cell.source, style: _text(10, color: AppColors.muted)),
              if (cell?.locked == true)
                const Icon(Icons.lock_outline, size: 14, color: AppColors.muted),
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
                    color: AppColors.muted),
              ],
            ),
            const SizedBox(height: 8),
            Text('Working $working · Weekly off $off · Holiday $holidays',
                style: _text(12, color: AppColors.muted)),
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
    final blanks = p.month.weekday - 1;
    final total = DateTime(p.month.year, p.month.month + 1, 0).day;

    return Column(
      children: [
        Row(
          children: [
            for (final w in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(child: Text(w, style: _text(10, color: AppColors.muted))),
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
    final dateKey = p.dateKey(date);
    final cell = e.cells[dateKey];
    final shown = _shown(e, dateKey, cell);

    return GestureDetector(
      onTap: () {
        if (_tool == _PaintTool.none) {
          p.selectDate(date);
          setState(() => _monthView = false);
          return;
        }
        _paint(e, dateKey, cell);
      },
      child: Container(
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: shown.assignment
              ? const Color(0xFFFFF7ED)
              : shown.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: shown.changed
              ? Border.all(color: AppColors.changeBorder, width: 1.6)
              : null,
        ),
        child: shown.assignment
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${date.day}',
                      style: _text(9, weight: FontWeight.w700, color: AppColors.muted)),
                  const Icon(Icons.replay_rounded,
                      size: 12, color: AppColors.changeBorder),
                ],
              )
            : Text(
                '${date.day}\n${shown.code}',
                maxLines: 2,
                textAlign: TextAlign.center,
                style: _text(9, weight: FontWeight.w700, color: shown.color),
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

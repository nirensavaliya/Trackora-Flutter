// lib/screens/shift/shift_pattern_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../data/models/shift_model.dart';
import '../../data/models/shift_pattern_model.dart';
import 'provider/shift_pattern_provider.dart';
import 'provider/shift_provider.dart';
import 'shift_pattern_form.dart';

const _dark = Color(0xFF1F2A30);

TextStyle _style(String font, double size, [Color color = _dark]) =>
    TextStyle(fontFamily: font, fontSize: size, color: color);

class ShiftPatternDetailScreen extends StatefulWidget {
  const ShiftPatternDetailScreen({
    super.key,
    required this.pattern,
    required this.shifts,
    required this.provider,
  });

  final ShiftPatternProvider provider;

  final ShiftPattern pattern;
  final List<Shift> shifts;

  @override
  State<ShiftPatternDetailScreen> createState() =>
      _ShiftPatternDetailScreenState();
}

class _ShiftPatternDetailScreenState extends State<ShiftPatternDetailScreen> {
  String? _company;

  // Reads the latest copy, so edits and new counts show at once.
  ShiftPattern get pattern =>
      widget.provider.byId(widget.pattern.id) ?? widget.pattern;

  Future<void> _menu(String action) async {
    if (action == 'edit') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ShiftPatternForm(
            provider: widget.provider,
            shifts: widget.shifts,
            pattern: pattern,
          ),
        ),
      );
      return;
    }
    final ok = await confirm(context, 'Delete "${pattern.name}"?', 'Delete');
    if (!ok) return;
    final error = await widget.provider.delete(pattern.id);
    if (!mounted) return;
    Fluttertoast.showToast(msg: error ?? 'Shift pattern deleted');
    if (error == null) Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    _loadCompany();
  }

  // The company name is optional, so a failure only hides it.
  Future<void> _loadCompany() async {
    try {
      final token = GetStorageData.readString(GetStorageData.token) ?? '';
      final response = await ApiService().getRequest(
        ApiConstants.tenants,
        headers: {'Authorization': 'Bearer $token'},
      );
      final name = response.data['data']['name']?.toString();
      if (mounted) setState(() => _company = name);
    } catch (e) {
      debugPrint('PATTERN COMPANY ERROR = $e');
    }
  }

  String _shift(String? id) {
    if (id == null) return '–';
    for (final s in widget.shifts) {
      if (s.id == id) return '${s.code} · ${s.startTime}–${s.endTime}';
    }
    return 'Unknown shift';
  }

  BoxDecoration get _box => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.18)),
  );

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: _style(FontFamily.poppinsSemiBold, 10, color)),
  );

  Widget _stat(String label, String value) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: _box,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _style(FontFamily.poppinsRegular, 12, AppColors.textGrey),
        ),
        const SizedBox(height: 4),
        Text(value, style: _style(FontFamily.poppinsBold, 18)),
      ],
    ),
  );

  Widget _schedule() {
    final everyN = pattern.changeMode == 'EVERY_N_WEEKS';
    final head = _style(FontFamily.poppinsSemiBold, 12, AppColors.textGrey);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: _box,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              '${pattern.typeLabel} Rotation Schedule',
              style: _style(FontFamily.poppinsBold, 14),
            ),
          ),
          const SizedBox(height: 10),
          // Seven days do not fit on a phone, so the table scrolls sideways.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 24,
              horizontalMargin: 14,
              columns: [
                DataColumn(label: Text('Week Block', style: head)),
                for (final day in kWeekDays.values)
                  DataColumn(label: Text(day.substring(0, 3), style: head)),
              ],
              rows: [
                for (final block in pattern.blocks)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          '${everyN ? 'Block' : 'Week'} ${block.week}',
                          style: _style(FontFamily.poppinsSemiBold, 12),
                        ),
                      ),
                      for (final key in kWeekDays.keys)
                        DataCell(
                          Text(
                            _shift(block.days[key]),
                            style: _style(FontFamily.poppinsRegular, 12),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.provider,
    builder: (context, _) => DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: AppBar(
          title: Text(
            'Shift pattern',
            style: _style(FontFamily.poppinsSemiBold, 16),
          ),
          actions: [
            PopupMenuButton<String>(
              onSelected: _menu,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 12, 15, 4),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(pattern.name, style: _style(FontFamily.poppinsBold, 18)),
                  pattern.isActive
                      ? _badge('Active', AppColors.appColor)
                      : _badge('Inactive', AppColors.danger),
                  _badge(pattern.typeLabel, const Color(0xFF28659A)),
                ],
              ),
            ),
            if (_company != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Text(
                  _company!,
                  style: _style(
                    FontFamily.poppinsRegular,
                    12,
                    AppColors.textGrey,
                  ),
                ),
              ),
            TabBar(
              isScrollable: false,
              tabAlignment: TabAlignment.fill,
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorWeight: 2.5,
              dividerColor: Colors.grey.shade200,
              labelColor: AppColors.appColor,
              unselectedLabelColor: AppColors.textGrey,
              indicatorColor: AppColors.appColor,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              labelStyle: const TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 11,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 11,
              ),
              tabs: [
                const Tab(
                  height: 46,
                  text: 'Summary',
                ),
                Tab(
                  height: 46,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Applicable Employees (${pattern.employeeCount})',
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(15),
                    children: [
                      _stat('Pattern type', pattern.typeLabel),
                      _stat('Rotation cadence', pattern.cadence),
                      _stat('Configured blocks', pattern.blockLabel),
                      _schedule(),
                    ],
                  ),
                  PatternEmployeesTab(
                    provider: widget.provider,
                    patternId: pattern.id,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}


Future<bool> confirm(BuildContext context, String title, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
        false;

// The response fields are not documented, so a few likely names are tried.
Map _person(Map e) => e['employee'] is Map ? e['employee'] as Map : e;

String _id(Map e) => '${e['employeeId'] ?? _person(e)['id']}';

String _text(dynamic v) {
  if (v is Map) {
    final full = '${v['firstName'] ?? ''} ${v['lastName'] ?? ''}'.trim();
    return '${v['name'] ?? v['fullName'] ?? v['displayName'] ?? full}';
  }
  return '${v ?? ''}';
}

String _name(Map e) => _text(_person(e));

String _code(Map e) =>
    '${_person(e)['employeeCode'] ?? _person(e)['code'] ?? ''}';

class PatternEmployeesTab extends StatefulWidget {
  const PatternEmployeesTab({
    super.key,
    required this.provider,
    required this.patternId,
  });

  final ShiftPatternProvider provider;
  final String patternId;

  @override
  State<PatternEmployeesTab> createState() => _PatternEmployeesTabState();
}

class _PatternEmployeesTabState extends State<PatternEmployeesTab> {
  List<Map>? _items; // null = loading
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await widget.provider.assigned(widget.patternId);
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _remove(Map e) async {
    if (!await confirm(context, 'Remove ${_name(e)}?', 'Remove')) return;
    final error = await widget.provider.unassign(widget.patternId, _id(e));
    Fluttertoast.showToast(msg: error ?? 'Employee removed');
    if (error == null) await _load();
  }

  Future<void> _assign() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AssignScreen(
          provider: widget.provider,
          patternId: widget.patternId,
          assigned: {for (final e in _items ?? <Map>[]) _id(e)},
        ),
      ),
    );
    await _load();
  }

  String _details(Map e) {
    final p = _person(e);
    return [
      _code(e),
      if (p['punchCode'] != null) 'Punch ${p['punchCode']}',
      _text(p['department']),
      _text(p['designation']),
      if (p['reportingManager'] != null)
        'Manager: ${_text(p['reportingManager'])}',
    ].where((v) => v.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: TextButton(onPressed: _load, child: Text('$_error\nRetry')),
      );
    }
    if (_items == null) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(15),
      children: [
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.appColor),
          onPressed: _assign,
          child: const Text('+ Assign Employees'),
        ),
        if (_items!.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Text('No employees assigned', textAlign: TextAlign.center),
          ),
        for (final e in _items!)
          Card(
            color: Colors.white,
            child: ListTile(
              title: Text(_name(e)),
              subtitle: Text(_details(e)),
              trailing: TextButton(
                onPressed: () => _remove(e),
                child: const Text('Remove'),
              ),
            ),
          ),
      ],
    );
  }
}

class _AssignScreen extends StatefulWidget {
  const _AssignScreen({
    required this.provider,
    required this.patternId,
    required this.assigned,
  });

  final ShiftPatternProvider provider;
  final String patternId;
  final Set<String> assigned;

  @override
  State<_AssignScreen> createState() => _AssignScreenState();
}

class _AssignScreenState extends State<_AssignScreen> {
  late final Future<List<Map>> _employees = widget.provider.allEmployees();
  final Set<String> _selected = {};
  DateTime _from = DateTime.now();
  String _query = '';
  bool _saving = false;

  // yyyy-MM-dd
  String get _date => _from.toIso8601String().substring(0, 10);

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _from,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date != null) setState(() => _from = date);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await widget.provider.assign(
      widget.patternId,
      _selected.toList(),
      _date,
    );
    Fluttertoast.showToast(msg: error ?? 'Employees assigned');
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assign Employees')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Name or code'),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
        ),
        ListTile(
          title: Text('Effective from: $_date'),
          trailing: const Icon(Icons.calendar_today_rounded),
          onTap: _pickDate,
        ),
        Expanded(
          child: FutureBuilder<List<Map>>(
            future: _employees,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = snapshot.data!
                  .where((e) => !widget.assigned.contains(_id(e)))
                  .where(
                    (e) => '${_name(e)} ${_code(e)}'.toLowerCase().contains(
                  _query,
                ),
              )
                  .toList();

              return ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final id = _id(list[i]);
                  return CheckboxListTile(
                    title: Text(_name(list[i])),
                    subtitle: Text(_code(list[i])),
                    value: _selected.contains(id),
                    onChanged: (v) => setState(
                          () => v == true ? _selected.add(id) : _selected.remove(id),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.appColor,
                minimumSize: const Size.fromHeight(46),
              ),
              onPressed: _selected.isEmpty || _saving ? null : _save,
              child: Text('Assign (${_selected.length})'),
            ),
          ),
        ),
      ],
    ),
  );
}
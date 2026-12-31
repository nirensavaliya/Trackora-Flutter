import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/shift/provider/shift_provider.dart';

import '../../../data/models/shift_model.dart';
import '../../core/widgets/common_textfild.dart';

class ShiftDetailView extends StatefulWidget {
  const ShiftDetailView({
    super.key,
    required this.shift,
    required this.provider,
    required this.onEdit,
  });

  final Shift shift;
  final ShiftProvider provider;
  final Future<void> Function(Shift) onEdit;

  @override
  State<ShiftDetailView> createState() => _ShiftDetailViewState();
}

class _ShiftDetailViewState extends State<ShiftDetailView> {
  String _query = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.provider.loadShiftDetails(widget.shift.id);
    });
  }

  Future<void> _load() async {
    await widget.provider.refreshShiftDetails(widget.shift.id);
  }

  Future<void> _edit(Shift shift) async {
    await widget.onEdit(shift);

    if (mounted) {
      await _load();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.provider,
      builder: (context, _) {
        final provider = widget.provider;

        // Use the latest copy after an edit.
        final s = provider.items.firstWhere(
          (e) => e.id == widget.shift.id,
          orElse: () => widget.shift,
        );

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            appBar: AppBar(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              title: const Text(
                'Shift details',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 16,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => _edit(s),
                ),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.white,
                tabs: [
                  const Tab(text: 'Summary'),
                  Tab(
                    text:
                        provider.assignmentRule != null &&
                            provider.assignmentRule!['enabled'] == true
                        ? 'Assignment rule (On)'
                        : 'Assignment rule',
                  ),
                  Tab(text: 'Employees (${provider.employees.length})'),
                  Tab(text: 'Versions (${provider.versions.length})'),
                ],
              ),
            ),
            body: Column(
              children: [
                _header(s),
                Expanded(
                  child:
                      provider.isDetailLoading &&
                          provider.employees.isEmpty &&
                          provider.assignmentRule == null &&
                          provider.versions.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : provider.detailError != null &&
                            provider.employees.isEmpty &&
                            provider.assignmentRule == null &&
                            provider.versions.isEmpty
                      ? _detailError()
                      : TabBarView(
                          children: [
                            _summary(s),

                            ShiftRuleTab(shiftId: s.id, provider: provider),
                            _employeeTab(provider.employees),
                            _versionTab(provider.versions),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 38,
              color: Colors.red,
            ),
            const SizedBox(height: 10),
            Text(
              widget.provider.detailError ?? 'Could not load shift details',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Shift s) {
    final type = switch (s.shiftType) {
      'FLEXI' => 'Flexi',
      'AUTO' => 'Auto',
      _ => 'Fixed',
    };

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                s.name,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 17,
                ),
              ),
              s.isActive
                  ? _badge('Active', AppColors.appColor)
                  : _badge('Inactive', AppColors.danger),
              if (s.isDefault) _badge('Default', const Color(0xFF28659A)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (widget.provider.companyName != null)
                widget.provider.companyName!,
              'Code: ${s.code}',
              'Type: $type',
            ].join(' · '),
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontFamily: FontFamily.poppinsSemiBold,
        color: color,
      ),
    ),
  );

  Widget _stat(String label, String value, String note, [Color? color]) => Card(
    color: Colors.white,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(
            value,
            style: TextStyle(
              fontFamily: FontFamily.poppinsBold,
              fontSize: 20,
              color: color,
            ),
          ),
          Text(note, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );

  Widget _snapshot() {
    final provider = widget.provider;

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rule-based assignment snapshot',
              style: TextStyle(fontFamily: FontFamily.poppinsSemiBold),
            ),
            const SizedBox(height: 8),
            if (provider.isDetailLoading && provider.assignmentRule == null)
              const LinearProgressIndicator()
            else if (provider.assignmentRule == null)
              const Text('No assignment rule yet')
            else
              _ruleSnapshot(provider.assignmentRule!, provider.shiftOptions),
            Align(
              alignment: Alignment.centerRight,
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      DefaultTabController.of(context).animateTo(1),
                  child: const Text('Manage rule'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ruleSnapshot(
    Map<String, dynamic> rule,
    Map<String, Map<String, String>> options,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (key, title, color) in [
          ('include', 'Include', AppColors.appColor),
          ('exclude', 'Exclude', AppColors.danger),
        ])
          for (final c in rule[key] as List? ?? [])
            _badge(
              '$title: ${ruleFieldLabel('${c['field']}')} = '
              '${(c['values'] as List? ?? []).map((v) {
                final field = '${c['field']}';
                return options[field]?['$v'] ?? '$v';
              }).join(', ')}',
              color,
            ),
      ],
    );
  }

  Widget _card(String title, List<(String, String)> rows) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontFamily: FontFamily.poppinsSemiBold),
          ),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(label, style: const TextStyle(fontSize: 12)),
                  ),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: FontFamily.poppinsSemiBold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  String _hm(int m) => '${m ~/ 60}h ${m % 60}m';

  int _minutes(String t) {
    final p = t.split(':');

    return (int.tryParse(p.first) ?? 0) * 60 + (int.tryParse(p.last) ?? 0);
  }

  Widget _summary(Shift s) {
    final gross = (_minutes(s.endTime) - _minutes(s.startTime) + 1440) % 1440;

    final effective = (gross - (s.breakPaid ? 0 : s.breakMinutes)).clamp(
      0,
      1440,
    );

    final window = (s.outPunchWindowHours * 60).round();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _stat(
          'Shift window',
          '${s.startTime} – ${s.endTime}',
          'Gross: ${_hm(gross)}',
        ),
        _stat(
          'Break window',
          _hm(s.breakMinutes),
          s.breakPaid ? 'Paid' : 'Unpaid',
        ),
        _stat(
          'Effective work hours',
          _hm(effective),
          'Full day: ${_hm((s.fullDayMinHours * 60).round())}',
          const Color(0xFF0A7FC9),
        ),
        if (s.dayTimings.isNotEmpty) _dayWiseTiming(s),
        _card('Attendance and grace rules (current version)', [
          ('Grace in', '${s.graceInMinutes} mins'),
          ('Grace out', '${s.graceOutMinutes} mins'),
          ('Daily grace bank', s.dailyGraceBank ? 'Enabled' : 'Disabled'),
          ('Half day minimum', _hm((s.halfDayMinHours * 60).round())),
          ('Full day minimum', _hm((s.fullDayMinHours * 60).round())),
          (
            'Out punch window',
            '${window ~/ 60}:${'${window % 60}'.padLeft(2, '0')}',
          ),
          (
            'Total hours calculation',
            s.totalHoursMethod == kFirstLast
                ? 'First clock-in & last clock-out'
                : 'Every valid clock-in & clock-out',
          ),
        ]),

        _snapshot(),
      ],
    );
  }

  Widget _employeeTab(dynamic data) {
    final q = _query.trim().toLowerCase();

    final list = (data as List).where((e) {
      return '${e['name']} ${e['employeeCode']} ${e['punchCode']}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: CommonTextField(
            controller: _searchController,
            hintText: 'Search name or code',
            fontSize: 13,
            borderRadius: 10,
            textInputAction: TextInputAction.search,
            prefix: const Icon(
              Icons.search_rounded,
              size: 20,
              color: Colors.grey,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No employees found'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final e = list[i];
                    final name = (e['name'] ?? 'E').toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.appColor.withValues(
                                  alpha: 0.10,
                                ),
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'E',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.appColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              Text(
                                'S.No${i + 1}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Divider(height: 1, color: Colors.grey.shade200),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Expanded(
                                child: _employeeInfo(
                                  'Employee Code',
                                  e['employeeCode'],
                                ),
                              ),
                              Expanded(
                                child: _employeeInfo(
                                  'Punch Code',
                                  e['punchCode'],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Expanded(
                                child: _employeeInfo(
                                  'Designation',
                                  e['designation'],
                                ),
                              ),
                              Expanded(
                                child: _employeeInfo(
                                  'Department',
                                  e['department'],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          _employeeInfo('Reporting Manager', e['manager']),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _range(String? from, String? to) =>
      (from ?? '').isEmpty || (to ?? '').isEmpty ? '–' : '$from – $to';

  TableRow _dayRow(List<String> cells, {bool header = false}) => TableRow(
    decoration: BoxDecoration(
      color: header ? const Color(0xFFF5F9FA) : Colors.white,
    ),
    children: [
      for (final text in cells)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Text(
            text,
            style: TextStyle(
              fontSize: header ? 11 : 12,
              fontFamily: header ? FontFamily.poppinsSemiBold : null,
            ),
          ),
        ),
    ],
  );

  Widget _dayWiseTiming(Shift s) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Day-Wise Timing',
            style: TextStyle(fontFamily: FontFamily.poppinsSemiBold),
          ),
          const SizedBox(height: 10),
          Table(
            columnWidths: const {
              0: FlexColumnWidth(1.1),
              1: FlexColumnWidth(1.3),
              2: FlexColumnWidth(1.3),
            },
            border: TableBorder.all(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            children: [
              _dayRow(['Working Day', 'Shift', 'Break'], header: true),
              for (final day in kWeekDays.entries)
                _dayRow([
                  day.value,
                  _range(
                    s.dayTimings[day.key]?.startTime,
                    s.dayTimings[day.key]?.endTime,
                  ),
                  _range(
                    s.dayTimings[day.key]?.breakFrom,
                    s.dayTimings[day.key]?.breakTo,
                  ),
                ]),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _employeeInfo(String label, dynamic value) {
    final text = value?.toString().trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          text.isNotEmpty ? text : '-',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  String _two(int n) => '$n'.padLeft(2, '0');

  /// "2026-12-30" -> "30-12-2026"
  String _date(dynamic value) {
    final d = DateTime.tryParse('${value ?? ''}');

    return d == null ? '-' : '${_two(d.day)}-${_two(d.month)}-${d.year}';
  }

  /// UTC from the server, shown in phone time.
  String _dateTime(dynamic value) {
    final d = DateTime.tryParse('${value ?? ''}')?.toLocal();

    return d == null
        ? '-'
        : '${_two(d.day)}/${_two(d.month)}/${d.year}, '
              '${_two(d.hour)}:${_two(d.minute)}';
  }

  Widget _versionTab(dynamic data) {
    final list = data as List;

    if (list.isEmpty) {
      return const Center(child: Text('No versions yet.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final v = list[i] as Map;
        final current = v['isCurrent'] == true;

        return Card(
          color: Colors.white,
          child: ListTile(
            title: Row(
              children: [
                Text(
                  _date(v['effectiveFrom']),
                  style: const TextStyle(fontFamily: FontFamily.poppinsBold),
                ),
                const SizedBox(width: 8),
                current
                    ? _badge('Current', AppColors.appColor)
                    : _badge('Past', Colors.brown),
              ],
            ),
            subtitle: Text(
              'Updated by: ${v['updatedBy'] ?? '-'}\n'
              '${_dateTime(v['updatedAt'])}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: OutlinedButton(
              onPressed: () => _showVersion(v),
              child: const Text('View'),
            ),
          ),
        );
      },
    );
  }

  void _showVersion(Map version) {
    final s = version['snapshot'] as Map? ?? {};

    num number(String key) => num.tryParse('${s[key] ?? ''}') ?? 0;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          'Version ${_date(version['effectiveFrom'])}',
          style: const TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 17,
          ),
        ),
        content: SingleChildScrollView(
          child: Wrap(
            spacing: 12,
            runSpacing: 14,
            children: [
              for (final (label, value) in [
                (
                  'Shift window',
                  '${s['startTime'] ?? '-'} – ${s['endTime'] ?? '-'}',
                ),
                ('Break', _hm(number('breakMinutes').toInt())),
                ('Grace in', '${number('graceInMinutes')} mins'),
                ('Grace out', '${number('graceOutMinutes')} mins'),
                ('Half day minimum', '${number('halfDayMinHours')}h'),
                ('Full day minimum', '${number('fullDayMinHours')}h'),
              ])
                SizedBox(
                  width: 120,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: const TextStyle(fontSize: 11)),
                      Text(
                        value,
                        style: const TextStyle(
                          fontSize: 13,
                          fontFamily: FontFamily.poppinsSemiBold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

typedef _Draft = Map<String, Set<String>>;

class ShiftRuleTab extends StatefulWidget {
  const ShiftRuleTab({
    super.key,
    required this.shiftId,
    required this.provider,
  });

  final String shiftId;
  final ShiftProvider provider;

  @override
  State<ShiftRuleTab> createState() => _ShiftRuleTabState();
}

class _ShiftRuleTabState extends State<ShiftRuleTab>
    with AutomaticKeepAliveClientMixin {
  bool _enabled = false;
  _Draft _include = {};
  _Draft _exclude = {};
  bool _saving = false;
  String? _error;

  // Keeps unsaved ticks when the user switches tabs.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final rule = widget.provider.assignmentRule;
    _enabled = rule?['enabled'] == true;
    _include = _read(rule?['include']);
    _exclude = _read(rule?['exclude']);
  }

  _Draft _read(dynamic list) {
    final draft = <String, Set<String>>{};

    for (final c in list as List? ?? []) {
      draft.putIfAbsent('${c['field']}', () => <String>{}).addAll([
        for (final v in c['values'] as List? ?? []) '$v',
      ]);
    }

    return draft;
  }

  /// Fields with nothing ticked are not sent.
  List<Map<String, dynamic>> _write(_Draft draft) => [
    for (final e in draft.entries)
      if (e.value.isNotEmpty) {'field': e.key, 'values': e.value.toList()},
  ];

  Future<void> _save() async {
    final apply = _enabled;
    final include = _write(_include);

    if (_enabled && include.isEmpty) {
      setState(() => _error = 'Select at least one Include value');
      return;
    }

    if (apply && !await _confirmApply()) return;
    if (!mounted) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.provider.saveShiftRule(
      widget.shiftId,
      enabled: _enabled,
      include: include,
      exclude: _write(_exclude),
      apply: apply,
    );

    if (!mounted) return;

    setState(() {
      _saving = false;
      _error = error;
    });

    if (error == null) {
      Fluttertoast.showToast(
        msg: apply ? 'Rule saved and applied' : 'Rule saved',
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
    }
  }

  Future<bool> _confirmApply() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Save and apply?'),
        content: const Text(
          'This can change which employees are assigned to this shift.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save and apply'),
          ),
        ],
      ),
    );

    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heading(),
              const SizedBox(height: 8),
              ..._section('Include', _include, AppColors.appColor),
              const SizedBox(height: 14),
              ..._section('Exclude', _exclude, AppColors.danger),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                    ),
                  ),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _saving ? null : _save,
                child: Text(
                  _saving ? 'Saving…' : 'Save & Apply Rule',
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heading() => Row(
    children: [
      const Expanded(
        child: Text(
          'Rule-Based Auto Assignment',
          style: TextStyle(fontFamily: FontFamily.poppinsBold, fontSize: 13),
        ),
      ),
      _option(
        'Active',
        _enabled,
        (v) => setState(() {
          _enabled = v;
          _error = null;
        }),
      ),
    ],
  );

  /// A small checkbox with its label. Tapping either one toggles it.
  Widget _option(String text, bool value, ValueChanged<bool> onChanged) {
    return InkWell(
      onTap: _saving ? null : () => onChanged(!value),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              value
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              size: 20,
              color: value ? AppColors.appColor : AppColors.textGrey,
            ),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: const TextStyle(fontSize: 13))),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(String title, _Draft draft, Color color) {
    final options = widget.provider.shiftOptions;
    final available = options.keys.where((f) => !draft.containsKey(f)).toList();

    return [
      Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 11,
                color: color,
              ),
            ),
          ),
          const Spacer(),
          PopupMenuButton<String>(
            enabled: !_saving && available.isNotEmpty,
            color: Colors.white,
            position: PopupMenuPosition.under,
            onSelected: (f) => setState(() => draft[f] = <String>{}),
            itemBuilder: (_) => [
              for (final f in available)
                PopupMenuItem(value: f, child: Text(ruleFieldLabel(f))),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '+ Add criteria',
                    style: TextStyle(
                      fontSize: 12,
                      color: available.isEmpty
                          ? AppColors.textGrey
                          : Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
      for (final entry in draft.entries)
        _criterion(
          title,
          entry.key,
          entry.value,
          draft,
          options[entry.key] ?? {},
        ),
    ];
  }

  Widget _criterion(
    String section,
    String field,
    Set<String> selected,
    _Draft draft,
    Map<String, String> names,
  ) {
    return Column(
      key: ValueKey('$section-$field'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 20, color: Colors.grey.shade200),
        Row(
          children: [
            Expanded(
              child: Text(
                ruleFieldLabel(field), // was: _capital(field)
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 14,
                ),
              ),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.appColor,
                visualDensity: VisualDensity.compact,
                side: BorderSide(color: Colors.grey.shade300),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _saving
                  ? null
                  : () => setState(() {
                      draft.remove(field);
                      _error = null;
                    }),
              child: const Text('Remove'),
            ),
          ],
        ),
        if (names.isEmpty && selected.isEmpty)
          const Text('No options available', style: TextStyle(fontSize: 12)),
        Wrap(
          spacing: 16,
          children: [
            // All options, plus any selected id that has no name.
            for (final id in {...names.keys, ...selected})
              _option(
                names[id] ?? id,
                selected.contains(id),
                (v) => setState(() {
                  v ? selected.add(id) : selected.remove(id);
                  _error = null;
                }),
              ),
          ],
        ),
      ],
    );
  }
}

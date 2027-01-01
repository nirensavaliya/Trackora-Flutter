// lib/screens/shift/shift_pattern_form.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../data/models/shift_model.dart';
import 'provider/shift_pattern_provider.dart';
import 'provider/shift_provider.dart';
import '../../data/models/shift_pattern_model.dart';

const kEveryNWeeks = 'EVERY_N_WEEKS';
// NOT CONFIRMED: check this value against the web app's Save request.
const kCalendarWeeks = 'CALENDAR_WEEKS';

class ShiftPatternForm extends StatefulWidget {
  const ShiftPatternForm({
    super.key,
    required this.provider,
    required this.shifts,
    this.pattern,
  });

  final ShiftPattern? pattern; // null = new pattern

  final ShiftPatternProvider provider;
  final List<Shift> shifts;

  @override
  State<ShiftPatternForm> createState() => _ShiftPatternFormState();
}

class _ShiftPatternFormState extends State<ShiftPatternForm> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _every = TextEditingController(text: '1');
  final List<Map<String, String?>> _blocks = [_emptyBlock()];
  String _type = 'WEEKLY';
  String _changeMode = kEveryNWeeks;
  bool _active = true;
  bool _saving = false;

  static Map<String, String?> _emptyBlock() => {
    for (final day in kWeekDays.keys) day: null,
  };

  bool get _byCalendar => _changeMode == kCalendarWeeks;

  String get _blockWord => _byCalendar ? 'Week' : 'Block';

  @override
  void initState() {
    super.initState();
    final p = widget.pattern;
    if (p == null) return;
    _name.text = p.name;
    _description.text = p.description;
    _every.text = '${p.everyWeeks}';
    _type = p.patternType;
    _changeMode = p.changeMode;
    _active = p.isActive;
    if (p.blocks.isNotEmpty) {
      _blocks
        ..clear()
        ..addAll(p.blocks.map((b) => {..._emptyBlock(), ...b.days}));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _every.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final every = int.tryParse(_every.text.trim()) ?? 0;
    final String? invalid = _name.text.trim().isEmpty
        ? 'Enter the pattern name'
        : !_byCalendar && (every < 1 || every > 12)
        ? 'Weeks must be from 1 to 12'
        : _blocks.any((b) => b.values.every((v) => v == null))
        ? 'Select at least one shift in each block'
        : null;
    if (invalid != null) {
      Fluttertoast.showToast(msg: invalid);
      return;
    }

    setState(() => _saving = true);
    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'patternType': _type,
      'changeMode': _changeMode,
      'everyWeeks': _byCalendar ? 1 : every,
      'isActive': _active,
      'blocks': [
        for (var i = 0; i < _blocks.length; i++)
          {'week': i + 1, 'days': _blocks[i]},
      ],
    };
    final old = widget.pattern;
    final error = old == null
        ? await widget.provider.create(body)
        : await widget.provider.update(old.id, body);
    if (!mounted) return;
    setState(() => _saving = false);
    Fluttertoast.showToast(msg: error ?? 'Shift pattern saved');
    if (error == null) Navigator.pop(context);
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: BorderSide(color: color),
  );

  InputDecoration _input({String? hint}) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade500),
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
    border: _border(Colors.grey.shade300),
    enabledBorder: _border(Colors.grey.shade300),
    focusedBorder: _border(AppColors.appColor),
  );

  static const _labelStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: Color(0xFF414B49),
  );

  Widget _field(String title, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: _labelStyle),
      const SizedBox(height: 8),
      child,
    ],
  );

  Widget _textField(String title, TextEditingController c, {String? hint}) =>
      _field(
        title,
        TextField(
          controller: c,
          style: const TextStyle(fontSize: 13),
          decoration: _input(hint: hint),
        ),
      );

  Widget _typeDropdown() => _field(
    'Shift Pattern Type',
    DropdownButtonFormField<String>(
      initialValue: _type,
      isExpanded: true,
      decoration: _input(),
      items: const [
        DropdownMenuItem(value: 'WEEKLY', child: Text('Weekly')),
        DropdownMenuItem(value: 'MONTHLY', child: Text('Monthly')),
        DropdownMenuItem(value: 'CUSTOM', child: Text('Custom')),
      ],
      onChanged: (v) => setState(() {
        _type = v!;
        if (v == 'MONTHLY') _changeMode = kCalendarWeeks;
        if (v == 'WEEKLY') _changeMode = kEveryNWeeks;
      }),
    ),
  );

  Widget _topFields(double width) {
    final fields = [
      _textField(
        'Shift Pattern',
        _name,
        hint: 'e.g. Rotational 3-shift pattern',
      ),
      _textField('Description', _description),
      _typeDropdown(),
    ];
    final wide = width >= 850;

    return Flex(
      direction: wide ? Axis.horizontal : Axis.vertical,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: wide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      spacing: 14,
      children: [for (final f in fields) wide ? Expanded(child: f) : f],
    );
  }

  Widget _radio(String mode, Widget child) => InkWell(
    onTap: () => setState(() => _changeMode = mode),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _changeMode == mode
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            size: 19,
            color: AppColors.appColor,
          ),
          const SizedBox(width: 7),
          Flexible(child: child),
        ],
      ),
    ),
  );

  Widget _changeSettings() => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 20,
    runSpacing: 8,
    children: [
      _radio(
        kEveryNWeeks,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Every', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 9),
            SizedBox(
              width: 55,
              child: TextField(
                controller: _every,
                enabled: !_byCalendar,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(fontSize: 13),
                decoration: _input().copyWith(
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text('week', style: TextStyle(fontSize: 13)),
          ],
        ),
      ),
      _radio(
        kCalendarWeeks,
        const Text(
          'Based on 1-6 calendar weeks in a month',
          style: TextStyle(fontSize: 13),
        ),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: _active,
            activeColor: AppColors.appColor,
            onChanged: (v) => setState(() => _active = v ?? true),
          ),
          const Text('Active', style: TextStyle(fontSize: 13)),
        ],
      ),
    ],
  );

  Widget _dayPicker(Map<String, String?> block, String day) {
    final selected = block[day];
    const small = TextStyle(fontSize: 12);

    return _field(
      kWeekDays[day]!.substring(0, 3),
      DropdownButtonFormField<String?>(
        initialValue: selected,
        isExpanded: true,
        decoration: _input(),
        hint: const Text('Select shift', style: small),
        items: [
          const DropdownMenuItem(
            value: null,
            child: Text('Select shift', style: small),
          ),
          for (final s in widget.shifts.where(
                (s) => s.isActive || s.id == selected,
          ))
            DropdownMenuItem(
              value: s.id,
              child: Text(
                '${s.code} · ${s.startTime}–${s.endTime}',
                style: small,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          // A saved shift that is no longer in the shift list.
          if (selected != null && !widget.shifts.any((s) => s.id == selected))
            DropdownMenuItem(
              value: selected,
              child: const Text('Unknown shift', style: small),
            ),
        ],
        onChanged: (v) => setState(() => block[day] = v),
      ),
    );
  }

  Widget _blockCard(int index) {
    final block = _blocks[index];

    return Container(
      // Without this key, removing a block leaves its values on screen.
      key: ObjectKey(block),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '$_blockWord ${index + 1}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (_blocks.length > 1)
                TextButton.icon(
                  onPressed: () => setState(() => _blocks.removeAt(index)),
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: const Text('Remove'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 1050 ? 7 : (width >= 600 ? 3 : 2);
              final itemWidth = (width - (columns - 1) * 8) / columns;

              return Wrap(
                spacing: 8,
                runSpacing: 12,
                children: [
                  for (final day in kWeekDays.keys)
                    SizedBox(width: itemWidth, child: _dayPicker(block, day)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  ButtonStyle get _outlined => OutlinedButton.styleFrom(
    foregroundColor: AppColors.appColor,
    side: BorderSide(color: Colors.grey.shade300),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.scaffoldBg,
    appBar: AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      title: Text(
        widget.pattern == null ? 'Add Shift Pattern' : 'Edit Shift Pattern',
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    body: LayoutBuilder(
      builder: (context, screen) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _topFields(screen.maxWidth),
            const SizedBox(height: 24),
            const Text(
              'Shift Pattern Changes',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _changeSettings(),
            const SizedBox(height: 16),
            for (var i = 0; i < _blocks.length; i++) _blockCard(i),
            OutlinedButton.icon(
              onPressed: _blocks.length >= 6
                  ? null
                  : () => setState(() => _blocks.add(_emptyBlock())),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add New'),
              style: _outlined,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  style: _outlined,
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: Text(_saving ? 'Saving…' : 'Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
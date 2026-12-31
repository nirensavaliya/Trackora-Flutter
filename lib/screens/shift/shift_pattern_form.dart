
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../data/models/shift_model.dart';
import 'provider/shift_pattern_provider.dart';
import 'provider/shift_provider.dart';

const kEveryNWeeks = 'EVERY_N_WEEKS';
const kCalendarWeeks = 'CALENDAR_WEEKS';

class ShiftPatternForm extends StatefulWidget {
  const ShiftPatternForm({
    super.key,
    required this.provider,
    required this.shifts,
  });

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

    final error = await widget.provider.create({
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'patternType': _type,
      'changeMode': _changeMode,
      'everyWeeks': _byCalendar ? 1 : every,
      'isActive': _active,
      'blocks': [
        for (var i = 0; i < _blocks.length; i++)
          {
            'week': i + 1,
            'days': _blocks[i],
          },
      ],
    });

    if (!mounted) return;

    setState(() => _saving = false);

    Fluttertoast.showToast(
      msg: error ?? 'Shift pattern added',
    );

    if (error == null) {
      Navigator.pop(context);
    }
  }

  InputDecoration _input({
    String? hint,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 13,
        color: Colors.grey.shade500,
      ),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(
          color: AppColors.appColor,
          width: 1.3,
        ),
      ),
    );
  }

  Widget _label(String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF414B49),
        ),
      ),
    );
  }

  Widget _textField({
    required String title,
    required TextEditingController controller,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(title),
        TextField(
          controller: controller,
          style: const TextStyle(fontSize: 13),
          decoration: _input(hint: hint),
        ),
      ],
    );
  }

  Widget _typeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Shift Pattern Type'),
        DropdownButtonFormField<String>(
          value: _type,
          isExpanded: true,
          decoration: _input(),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 20,
          ),
          items: const [
            DropdownMenuItem(
              value: 'WEEKLY',
              child: Text('Weekly'),
            ),
            DropdownMenuItem(
              value: 'MONTHLY',
              child: Text('Monthly'),
            ),
            DropdownMenuItem(
              value: 'CUSTOM',
              child: Text('Custom'),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;

            setState(() {
              _type = value;

              if (value == 'MONTHLY') {
                _changeMode = kCalendarWeeks;
              } else if (value == 'WEEKLY') {
                _changeMode = kEveryNWeeks;
              }
            });
          },
        ),
      ],
    );
  }

  Widget _topFields(double width) {
    if (width >= 850) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _textField(
              title: 'Shift Pattern',
              controller: _name,
              hint: 'e.g. Rotational 3-shift pattern',
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _textField(
              title: 'Description',
              controller: _description,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: _typeDropdown()),
        ],
      );
    }

    return Column(
      children: [
        _textField(
          title: 'Shift Pattern',
          controller: _name,
          hint: 'e.g. Rotational 3-shift pattern',
        ),
        const SizedBox(height: 14),
        _textField(
          title: 'Description',
          controller: _description,
        ),
        const SizedBox(height: 14),
        _typeDropdown(),
      ],
    );
  }

  Widget _radioOption({
    required String mode,
    required Widget child,
  }) {
    final selected = _changeMode == mode;

    return InkWell(
      onTap: () => setState(() => _changeMode = mode),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 19,
              color: selected
                  ? AppColors.appColor
                  : Colors.grey.shade500,
            ),
            const SizedBox(width: 7),
            child,
          ],
        ),
      ),
    );
  }

  Widget _changeSettings() {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 20,
      runSpacing: 8,
      children: [
        _radioOption(
          mode: kEveryNWeeks,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Every', style: TextStyle(fontSize: 13)),
              const SizedBox(width: 9),
              SizedBox(
                width: 55,
                height: 30,
                child: TextField(
                  controller: _every,
                  enabled: !_byCalendar,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: const TextStyle(fontSize: 13),
                  decoration: _input(),
                ),
              ),
              const SizedBox(width: 8),
              const Text('week', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        _radioOption(
          mode: kCalendarWeeks,
          child: const Text(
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
              visualDensity: VisualDensity.compact,
              onChanged: (value) {
                setState(() => _active = value ?? true);
              },
            ),
            const Text(
              'Active',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      ],
    );
  }

  Widget _dayPicker(
      Map<String, String?> block,
      String day,
      ) {
    final activeShifts =
    widget.shifts.where((shift) => shift.isActive).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          kWeekDays[day]!.substring(0, 3),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF414B49),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          initialValue: block[day],
          isExpanded: true,
          decoration: _input(),
          hint: const Text(
            'Select shift',
            style: TextStyle(fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text(
                'Select shift',
                style: TextStyle(fontSize: 12),
              ),
            ),
            for (final shift in activeShifts)
              DropdownMenuItem<String?>(
                value: shift.id,
                child: Text(
                  '${shift.code} · ${shift.startTime}–${shift.endTime}',
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) {
            setState(() => block[day] = value);
          },
        ),
      ],
    );
  }

  Widget _blockCard(int index) {
    final block = _blocks[index];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$_blockWord ${index + 1}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF202A28),
                ),
              ),
              const Spacer(),
              if (_blocks.length > 1)
                TextButton.icon(
                  onPressed: () {
                    setState(() => _blocks.removeAt(index));
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                  ),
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
              if (constraints.maxWidth >= 1050) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final day in kWeekDays.keys)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: day == 'SUN' ? 0 : 10,
                          ),
                          child: _dayPicker(block, day),
                        ),
                      ),
                  ],
                );
              }

              final columns = constraints.maxWidth >= 600 ? 3 : 2;

              return GridView.builder(
                itemCount: kWeekDays.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                  mainAxisExtent: 80,
                ),
                itemBuilder: (context, index) {
                  final day = kWeekDays.keys.elementAt(index);
                  return _dayPicker(block, day);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _addButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: _blocks.length >= 6
            ? null
            : () {
          setState(() => _blocks.add(_emptyBlock()));
        },
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add New'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.appColor,
          side: BorderSide(color: Colors.grey.shade300),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }

  Widget _actionButtons() {
    return Row(
      children: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.appColor,
            side: BorderSide(color: Colors.grey.shade300),
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 10),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.appColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          child: _saving
              ? const SizedBox(
            height: 17,
            width: 17,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Text('Save'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Add Shift Pattern',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, screenConstraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _topFields(screenConstraints.maxWidth),
                const SizedBox(height: 24),
                const Text(
                  'Shift Pattern Changes',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF202A28),
                  ),
                ),
                const SizedBox(height: 12),
                _changeSettings(),
                const SizedBox(height: 16),
                for (var i = 0; i < _blocks.length; i++)
                  _blockCard(i),
                _addButton(),
                const SizedBox(height: 20),
                _actionButtons(),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

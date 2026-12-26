import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../screens/company_setting/providers/shift_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

Color colourFromHex(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return Color(0xFF000000 | (value ?? 0x00665E));
}

String colourToHex(Color c) {
  String two(double v) => (v * 255).round().toRadixString(16).padLeft(2, '0');
  return '#${two(c.r)}${two(c.g)}${two(c.b)}';
}

TimeOfDay parseTime(String value) {
  final parts = value.split(':');
  return TimeOfDay(
    hour: int.tryParse(parts.first) ?? 9,
    minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
  );
}

const _fieldStyle = TextStyle(
  fontFamily: FontFamily.poppinsMedium,
  fontSize: 14,
  color: Color(0xFF1F2A30),
);

InputDecoration _fieldDecoration() => InputDecoration(
  isDense: true,
  errorMaxLines: 2,
  filled: true,
  fillColor: const Color(0xFFF5F8F7),
  errorStyle: const TextStyle(
    fontFamily: FontFamily.poppinsRegular,
    fontSize: 12,
    color: AppColors.danger,
  ),
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Color(0xFFE2E8E6)),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Color(0xFFE2E8E6)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.appColor),
  ),
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.danger),
  ),
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.danger),
  ),
);

/// Kholne se pehle `provider.initForm(shift)` call hona chahiye.
class ShiftFormDialog extends StatefulWidget {
  const ShiftFormDialog({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final ShiftProvider provider;
  final bool isEdit;

  @override
  State<ShiftFormDialog> createState() => _ShiftFormDialogState();
}

class _ShiftFormDialogState extends State<ShiftFormDialog> {
  final _formKey = GlobalKey<FormState>();

  ShiftProvider get _p => widget.provider;

  Future<void> _pickTime(bool isStart) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _p.startTime : _p.endTime,
    );
    if (picked == null) return;
    isStart ? _p.setStartTime(picked) : _p.setEndTime(picked);
  }

  Future<void> _pickColour() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDialog<Color>(
      context: context,
      builder: (_) => _ColourPickerDialog(initial: colourFromHex(_p.colour)),
    );
    if (picked == null) return;
    _p.setColour(colourToHex(picked));
  }

  Future<void> _save() async {
    if (_p.isSaving || !_formKey.currentState!.validate()) return;

    final error = await _p.saveShift();
    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      _error(error);
    }
  }

  void _error(String message) {
    Fluttertoast.showToast(
      msg: message,
      backgroundColor: AppColors.danger,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _p,
      builder: (context, _) => _dialog(),
    );
  }

  Widget _dialog() {
    return PopScope(
      canPop: !_p.isSaving,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.isEdit ? 'Edit shift' : 'New shift',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 18,
                        color: AppColors.appColor,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _p.isSaving
                        ? null
                        : () => Navigator.pop(context, false),
                    icon: const Icon(Icons.close_rounded, size: 22),
                    color: AppColors.textGrey,
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                child: Form(key: _formKey, child: _fields()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _p.isSaving
                          ? null
                          : () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.appColor,
                        side: const BorderSide(color: AppColors.appColor),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.appColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.appColor.withValues(
                          alpha: 0.6,
                        ),
                        elevation: 0,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _p.isSaving ? null : _save,
                      child: _p.isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save',
                              style: TextStyle(
                                fontFamily: FontFamily.poppinsSemiBold,
                                fontSize: 14,
                              ),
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
  }

  Widget _fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row(
          _labelled('Name', _textField(_p.nameController)),
          _labelled('Code', _textField(_p.codeController, caps: true)),
        ),
        _row(
          _labelled('Start (IST)', _timeField(_p.startTime, true)),
          _labelled('End (IST)', _timeField(_p.endTime, false)),
        ),
        _row(
          _labelled('Break (minutes)', _intField(_p.breakController)),
          _labelled('Colour', _colourField()),
        ),
        _row(
          _labelled('Grace in (minutes)', _intField(_p.graceInController)),
          _labelled('Grace out (minutes)', _intField(_p.graceOutController)),
        ),
        _row(
          _labelled(
            'Half day after (hours)',
            _hoursField(_p.halfDayController),
          ),
          _labelled(
            'Full day after (hours)',
            _hoursField(
              _p.fullDayController,
              extra: (value) {
                final half = double.tryParse(_p.halfDayController.text.trim());
                return half != null && value < half
                    ? 'Less than half day'
                    : null;
              },
            ),
          ),
        ),
        _check(
          'Night shift (ends next day)',
          _p.isNightShift,
          _p.setNightShift,
        ),
        _check(
          'Default for people with no assignment',
          _p.isDefault,
          _p.setDefault,
        ),
        _check('Active', _p.isActive, _p.setActive),
        const SizedBox(height: 8),
        const Text(
          'Late = in after start + grace in. Early going = out before end − '
          'grace out. Half and full day are measured on the time between in '
          'and out.',
          style: TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 11,
            color: AppColors.textGrey,
          ),
        ),
      ],
    );
  }

  Widget _row(Widget left, Widget right) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    ),
  );

  Widget _labelled(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 12,
          color: Color(0xFF1F2A30),
        ),
      ),
      const SizedBox(height: 5),
      field,
    ],
  );

  Widget _textField(TextEditingController controller, {bool caps = false}) {
    return TextFormField(
      controller: controller,
      readOnly: _p.isSaving,
      style: _fieldStyle,
      textInputAction: TextInputAction.next,
      textCapitalization: caps
          ? TextCapitalization.characters
          : TextCapitalization.words,
      decoration: _fieldDecoration(),
      validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
    );
  }

  Widget _intField(TextEditingController controller) {
    return TextFormField(
      controller: controller,
      readOnly: _p.isSaving,
      style: _fieldStyle,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _fieldDecoration(),
      validator: (v) =>
          int.tryParse((v ?? '').trim()) == null ? 'Required' : null,
    );
  }

  Widget _hoursField(
    TextEditingController controller, {
    String? Function(double value)? extra,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: _p.isSaving,
      style: _fieldStyle,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      decoration: _fieldDecoration(),
      validator: (v) {
        final value = double.tryParse((v ?? '').trim());
        if (value == null || value > 24) return 'Enter 0 to 24';
        return extra?.call(value);
      },
    );
  }

  Widget _timeField(TimeOfDay time, bool isStart) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _p.isSaving ? null : () => _pickTime(isStart),
      child: InputDecorator(
        decoration: _fieldDecoration().copyWith(
          suffixIcon: const Icon(Icons.schedule_rounded, size: 18),
          suffixIconConstraints: const BoxConstraints(minWidth: 34),
        ),
        child: Text(time.format(context), maxLines: 1, style: _fieldStyle),
      ),
    );
  }

  Widget _colourField() {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _p.isSaving ? null : _pickColour,
      child: InputDecorator(
        decoration: _fieldDecoration(),
        child: Container(
          height: 20,
          decoration: BoxDecoration(
            color: colourFromHex(_p.colour),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  Widget _check(String label, bool value, void Function(bool) onChanged) {
    return CheckboxListTile(
      value: value,
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      visualDensity: VisualDensity.compact,
      activeColor: AppColors.appColor,
      title: Text(
        label,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsMedium,
          fontSize: 13,
          color: Color(0xFF1F2A30),
        ),
      ),
      onChanged: _p.isSaving ? null : (v) => onChanged(v ?? false),
    );
  }
}

class _ColourPickerDialog extends StatefulWidget {
  const _ColourPickerDialog({required this.initial});

  final Color initial;

  @override
  State<_ColourPickerDialog> createState() => _ColourPickerDialogState();
}

class _ColourPickerDialogState extends State<_ColourPickerDialog> {
  static const _presets = [
    '#00665e',
    '#1565c0',
    '#6a1b9a',
    '#c2185b',
    '#c62828',
    '#ef6c00',
    '#f9a825',
    '#2e7d32',
    '#5d4037',
    '#455a64',
    '#0d0d0d',
    '#00838f',
  ];

  late HSVColor _hsv = HSVColor.fromColor(widget.initial);

  @override
  Widget build(BuildContext context) {
    final colour = _hsv.toColor();

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Select colour',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsBold,
                      fontSize: 18,
                      color: AppColors.appColor,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 22),
                  color: AppColors.textGrey,
                ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(right: 10, top: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colour,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        colourToHex(colour),
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 14,
                          color: colour.computeLuminance() > 0.5
                              ? Colors.black
                              : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final hex in _presets)
                          GestureDetector(
                            onTap: () => setState(
                              () =>
                                  _hsv = HSVColor.fromColor(colourFromHex(hex)),
                            ),
                            child: CircleAvatar(
                              radius: 17,
                              backgroundColor: colourFromHex(hex),
                              child: colourToHex(colour) == hex
                                  ? const Icon(
                                      Icons.check,
                                      size: 18,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _slider(
                      'Hue',
                      _hsv.hue,
                      360,
                      (v) => _hsv = _hsv.withHue(v),
                    ),
                    _slider(
                      'Saturation',
                      _hsv.saturation,
                      1,
                      (v) => _hsv = _hsv.withSaturation(v),
                    ),
                    _slider(
                      'Brightness',
                      _hsv.value,
                      1,
                      (v) => _hsv = _hsv.withValue(v),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.appColor,
                              side: const BorderSide(color: AppColors.appColor),
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                fontFamily: FontFamily.poppinsSemiBold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context, colour),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.appColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Select',
                              style: TextStyle(
                                fontFamily: FontFamily.poppinsSemiBold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    double max,
    void Function(double) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            fontSize: 12,
            color: Color(0xFF1F2A30),
          ),
        ),
        Slider(
          value: value,
          max: max,
          activeColor: _hsv.toColor(),
          onChanged: (v) => setState(() => onChanged(v)),
        ),
      ],
    );
  }
}

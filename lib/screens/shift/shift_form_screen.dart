import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/shift/provider/shift_provider.dart';

class ShiftFormScreen extends StatefulWidget {
  const ShiftFormScreen({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final ShiftProvider provider;
  final bool isEdit;

  @override
  State<ShiftFormScreen> createState() => _ShiftFormScreenState();
}

class _ShiftFormScreenState extends State<ShiftFormScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _error;

  ShiftProvider get p => widget.provider;

  String get _type {
    switch (p.shiftType) {
      case 'FLEXI':
        return 'Flexi';
      case 'AUTO':
        return 'Auto';
      default:
        return 'Fixed';
    }
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() => _error = 'Fill in the highlighted fields');
      return;
    }

    setState(() => _error = null);

    final error = await p.saveShift();

    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.scaffoldBg,

          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: p.isSaving ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            ),
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.isEdit ? 'Edit' : 'Add'} $_type Shift',
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  widget.isEdit
                      ? 'Update shift configuration'
                      : 'Create a new shift configuration',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),

          body: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _section(
                      title: 'Basic information',
                      subtitle: 'Enter the basic shift details',
                      icon: Icons.badge_outlined,
                      children: [
                        _text(
                          'Shift code',
                          p.codeController,
                          hint: 'e.g. FS-01',
                        ),
                        _text(
                          'Shift name',
                          p.nameController,
                          hint: 'e.g. Fixed Morning Shift',
                        ),
                        _text(
                          'Description',
                          p.descriptionController,
                          required: false,
                          maxLines: 1,
                        ),
                      ],
                    ),

                    if (p.shiftType == 'AUTO')
                      _section(
                        title: 'Slots',
                        subtitle: 'Add the timing slots for this shift',
                        icon: Icons.schedule_rounded,
                        children: [
                          for (var i = 0; i < p.slots.length; i++)
                            _slot(i, p.slots[i]),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () =>
                                p.update(() => p.slots.add(AutoSlot())),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add new'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.appColor,
                            ),
                          ),
                          _check(
                            'Is break paid?',
                            p.breakPaid,
                                (v) => p.update(() => p.breakPaid = v),
                          ),
                        ],
                      )
                    else
                      _section(
                        title: 'Shift timing',
                        subtitle: 'Configure working hours and break timings',
                        icon: Icons.schedule_rounded,
                        children: [
                          _check(
                            'Different time for different days',
                            p.perDay,
                            p.setPerDay,
                          ),
                          _check(
                            'Is break flexible?',
                            p.breakFlexible,
                                (v) => p.update(() => p.breakFlexible = v),
                          ),
                          if (p.shiftType != 'FLEXI')
                            _check(
                              'Is break paid?',
                              p.breakPaid,
                                  (v) => p.update(() => p.breakPaid = v),
                            ),
                          const SizedBox(height: 8),
                          if (p.perDay)
                            ...p.days.entries.map(
                                  (e) => _timing(kWeekDays[e.key]!, e.value),
                            )
                          else
                            _timing('All days', p.allDays),
                        ],
                      ),

                    _section(
                      title: 'Applicable to',
                      subtitle: 'Configure attendance settings',
                      icon: Icons.fact_check_outlined,
                      children: [
                        if (p.shiftType != 'FLEXI')
                          _pair(
                            _number('Grace in (min)', p.graceInController, 600),
                            _number(
                              'Grace out (min)',
                              p.graceOutController,
                              600,
                            ),
                          ),
                        _pair(
                          _number(
                            'Half day (min hrs)',
                            p.halfDayController,
                            24,
                            decimal: true,
                          ),
                          _number(
                            'Full day (min hrs)',
                            p.fullDayController,
                            24,
                            decimal: true,
                          ),
                        ),
                        _number(
                          'Out punch window (max hrs)',
                          p.outPunchController,
                          24,
                          decimal: true,
                        ),
                        const SizedBox(height: 8),
                        if (p.shiftType != 'FLEXI')
                          _check(
                            'Is daily grace minutes based?',
                            p.dailyGraceBank,
                                (v) => p.update(() => p.dailyGraceBank = v),
                          ),
                        _check(
                          'Default shift',
                          p.isDefault,
                              (v) => p.update(() => p.isDefault = v),
                        ),
                        _check(
                          'Active',
                          p.isActive,
                              (v) => p.update(() => p.isActive = v),
                        ),
                      ],
                    ),

                    _section(
                      title: 'Total hours calculation',
                      subtitle: 'Select how working hours are calculated',
                      icon: Icons.calculate_outlined,
                      children: [
                        _radioOption(
                          kFirstLast,
                          'First clock-in & last clock-out',
                          'Calculate between the first and last punch.',
                        ),

                        _radioOption(
                          kEveryValid,
                          'Every valid clock-in & clock-out',
                          'Calculate using all valid punch pairs.',
                        ),
                      ],
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.danger,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: p.isSaving
                          ? null
                          : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black87,
                        side: BorderSide(color: Colors.grey.shade300),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: FilledButton(
                      onPressed: p.isSaving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.appColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: p.isSaving
                          ? const SizedBox(
                              height: 19,
                              width: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.isEdit ? 'Update Shift' : 'Save Shift',
                              style: const TextStyle(
                                fontFamily: FontFamily.poppinsSemiBold,
                                fontSize: 13,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  Widget _slot(int index, AutoSlot s) {
    return Container(
      key: ObjectKey(s),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8ECEF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Slot ${index + 1}',
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove slot',
                onPressed: () => p.update(() => p.slots.remove(s)),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                  size: 20,
                ),
              ),
            ],
          ),
          TextFormField(
            initialValue: s.name,
            style: const TextStyle(fontSize: 13),
            decoration: _decoration('Shift name'),
            onChanged: (v) => s.name = v,
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
          _pair(
            _time('Clock in from', s.clockInFrom, (v) => s.clockInFrom = v),
            _time('Clock in to', s.clockInTo, (v) => s.clockInTo = v),
          ),
          _pair(
            _time('Shift from', s.start, (v) => s.start = v),
            _time('Shift to', s.end, (v) => s.end = v),
          ),
          _pair(
            _time('Break from', s.breakFrom, (v) => s.breakFrom = v),
            _time('Break to', s.breakTo, (v) => s.breakTo = v),
          ),
          const SizedBox(height: 10),
          _durationInfo(
            'Work hours',
            _hm(s.effective(p.breakPaid)),
            highlight: true,
          ),
        ],
      ),
    );
  }
  // ─────────────────────────────────────
  // Section container
  // ─────────────────────────────────────

  Widget _section({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE9ECEF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: AppColors.appColor.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.appColor, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 8),

          ...children,
        ],
      ),
    );
  }

  // ─────────────────────────────────────
  // Text fields
  // ─────────────────────────────────────

  InputDecoration _decoration(String label, [String? hint]) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFFAFBFC),
      labelStyle: TextStyle(
        fontFamily: FontFamily.poppinsRegular,
        fontSize: 12,
        color: Colors.grey.shade700,
      ),
      hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE3E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE3E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.appColor, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }

  Widget _text(
    String label,
    TextEditingController controller, {
    String? hint,
    bool required = true,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(fontSize: 13),
        decoration: _decoration(label, hint),
        validator: (v) {
          return required && (v ?? '').trim().isEmpty ? 'Required' : null;
        },
      ),
    );
  }

  Widget _number(
    String label,
    TextEditingController controller,
    num max, {
    bool decimal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(fontSize: 13),
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            RegExp(decimal ? r'[0-9.]' : r'[0-9]'),
          ),
        ],
        decoration: _decoration(label),
        validator: (v) {
          final n = num.tryParse((v ?? '').trim());

          return n == null || n < 0 || n > max ? 'Enter 0 to $max' : null;
        },
      ),
    );
  }

  // Responsive pair
  Widget _pair(Widget a, Widget b) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 400) {
          return Column(children: [a, b]);
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 10),
            Expanded(child: b),
          ],
        );
      },
    );
  }

  // ─────────────────────────────────────
  // Checkbox
  // ─────────────────────────────────────

  Widget _check(String title, bool value, ValueChanged<bool> onChanged) {
    return CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsRegular,
          fontSize: 12,
        ),
      ),
      dense: true,
      visualDensity: VisualDensity.compact,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppColors.appColor,
      checkboxShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  // ─────────────────────────────────────
  // Time picker
  // ─────────────────────────────────────

  Widget _time(String label, TimeOfDay? value, ValueChanged<TimeOfDay> set) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          FocusManager.instance.primaryFocus?.unfocus();

          final picked = await showTimePicker(
            context: context,
            initialTime: value ?? const TimeOfDay(hour: 9, minute: 0),
          );

          if (picked != null && mounted) {
            p.update(() => set(picked));
          }
        },
        child: InputDecorator(
          decoration: _decoration(label).copyWith(
            suffixIcon: const Icon(
              Icons.access_time_rounded,
              size: 18,
              color: AppColors.appColor,
            ),
          ),
          child: Text(
            value?.format(context) ?? '--:--',
            style: TextStyle(
              fontFamily: FontFamily.poppinsMedium,
              fontSize: 12,
              color: value == null ? Colors.grey.shade500 : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  String _hm(int minutes) {
    return '${minutes ~/ 60}h ${minutes % 60}m';
  }

  // ─────────────────────────────────────
  // Timing card
  // ─────────────────────────────────────

  Widget _timing(String day, TimingRow r) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8ECEF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 17,
                color: AppColors.appColor,
              ),
              const SizedBox(width: 7),
              Text(
                day,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 13,
                ),
              ),
            ],
          ),

          _pair(
            _time('Shift from', r.start, (v) => r.start = v),
            _time('Shift to', r.end, (v) => r.end = v),
          ),

          _pair(
            _time('Break from', r.breakFrom, (v) => r.breakFrom = v),
            _time('Break to', r.breakTo, (v) => r.breakTo = v),
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _durationInfo('Gross', _hm(r.gross)),
                _durationInfo('Break', _hm(r.breakGross)),
                _durationInfo(
                  'Effective',
                  _hm(r.effective(p.breakPaid)),
                  highlight: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _durationInfo(String label, String value, {bool highlight = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            fontSize: 12,
            color: highlight ? AppColors.appColor : Colors.black87,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────
  // Radio options
  // ─────────────────────────────────────

  Widget _radioOption(String value, String title, String subtitle) {
    final selected = p.totalHoursMethod == value;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        p.update(() => p.totalHoursMethod = value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: p.totalHoursMethod,
              activeColor: AppColors.appColor,
              onChanged: (v) {
                if (v != null) {
                  p.update(() => p.totalHoursMethod = v);
                }
              },
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      fontSize: 12,
                      color: selected ? AppColors.appColor : Colors.black87,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

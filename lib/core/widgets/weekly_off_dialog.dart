import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../data/models/weekly_off_model.dart';
import '../../screens/company_setting/providers/weekly_off_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

const _fieldStyle = TextStyle(
  fontFamily: FontFamily.poppinsMedium,
  fontSize: 14,
  color: Color(0xFF1F2A30),
);

InputDecoration _fieldDecoration() => InputDecoration(
  isDense: true,
  filled: true,
  fillColor: const Color(0xFFF5F8F7),
  hintStyle: const TextStyle(
    fontFamily: FontFamily.poppinsRegular,
    fontSize: 13,
    color: AppColors.textGrey,
  ),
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

/// Kholne se pehle `provider.initForm(pattern)` call hona chahiye.
class WeeklyOffFormDialog extends StatefulWidget {
  const WeeklyOffFormDialog({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final WeeklyOffProvider provider;
  final bool isEdit;

  @override
  State<WeeklyOffFormDialog> createState() => _WeeklyOffFormDialogState();
}

class _WeeklyOffFormDialogState extends State<WeeklyOffFormDialog> {
  final _formKey = GlobalKey<FormState>();

  WeeklyOffProvider get _p => widget.provider;

  Future<void> _save() async {
    if (_p.isSaving || !_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final error = await _p.save();
    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      Fluttertoast.showToast(
        msg: error,
        backgroundColor: AppColors.danger,
        textColor: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _p,
      builder: (context, _) => PopScope(
        canPop: !_p.isSaving,
        child: Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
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
                        widget.isEdit
                            ? 'Edit weekly-off pattern'
                            : 'New weekly-off pattern',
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
              _buttons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Name',
          style: TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            fontSize: 12,
            color: Color(0xFF1F2A30),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _p.nameController,
          readOnly: _p.isSaving,
          style: _fieldStyle,
          textCapitalization: TextCapitalization.words,
          decoration: _fieldDecoration().copyWith(
            hintText: 'Enter pattern name',
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Name is required' : null,
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF5F8F7),
            border: Border.all(color: const Color(0xFFE2E8E6)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (final day in weekDays.entries) ...[
                if (day.key != 'MON')
                  Divider(
                    height: 1,
                    color: AppColors.textGrey.withValues(alpha: 0.15),
                  ),
                _dayRow(day.key, day.value),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _p.isDefault,
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.appColor,
          title: const Text(
            'Default for people with no assignment',
            style: TextStyle(
              fontFamily: FontFamily.poppinsMedium,
              fontSize: 13,
              color: Color(0xFF1F2A30),
            ),
          ),
          onChanged: _p.isSaving ? null : (v) => _p.setDefault(v ?? false),
        ),
        Text(
          describeRules(_p.formRules),
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 12,
            color: AppColors.textGrey,
          ),
        ),
      ],
    );
  }

  Widget _dayRow(String key, String label) {
    final mode = _p.modes[key]!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 13,
                    color: Color(0xFF1F2A30),
                  ),
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<OffMode>(
                  value: mode,
                  dropdownColor: Colors.white,
                  style: _fieldStyle.copyWith(fontSize: 13),
                  items: [
                    for (final m in OffMode.values)
                      DropdownMenuItem(
                        value: m,
                        child: Text(
                          m.label,
                          style: _fieldStyle.copyWith(fontSize: 13),
                        ),
                      ),
                  ],
                  onChanged: _p.isSaving
                      ? null
                      : (m) {
                          if (m != null) _p.setMode(key, m);
                        },
                ),
              ),
            ],
          ),
          if (mode == OffMode.someWeeks) ...[
            const Text(
              'Only these weeks of the month',
              style: TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 11,
                color: AppColors.textGrey,
              ),
            ),
            Wrap(
              spacing: 4,
              children: [
                for (final week in weekLabels.entries)
                  _weekBox(key, week.key, week.value),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _weekBox(String day, int week, String label) {
    final selected = _p.weeks[day]!.contains(week);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: _p.isSaving ? null : () => _p.toggleWeek(day, week, !selected),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: selected,
            visualDensity: VisualDensity.compact,
            activeColor: AppColors.appColor,
            onChanged: _p.isSaving
                ? null
                : (v) => _p.toggleWeek(day, week, v ?? false),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 12,
                color: Color(0xFF1F2A30),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buttons() {
    return Padding(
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
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../data/models/attendance_policy_model.dart';
import '../../screens/company_setting/providers/attendanc_policy_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

/// Kholne se pehle `provider.initForm(policy)` call hona chahiye.
class AttendancePolicyFormDialog extends StatefulWidget {
  const AttendancePolicyFormDialog({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final AttendancePolicyProvider provider;
  final bool isEdit;

  @override
  State<AttendancePolicyFormDialog> createState() =>
      _AttendancePolicyFormDialogState();
}

class _AttendancePolicyFormDialogState
    extends State<AttendancePolicyFormDialog> {
  final _formKey = GlobalKey<FormState>();

  AttendancePolicyProvider get _p => widget.provider;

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
            horizontal: 14,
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
                            ? 'Edit attendance policy'
                            : 'New attendance policy',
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _labelled(
          'Name',
          TextFormField(
            controller: _p.nameController,
            readOnly: _p.isSaving,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsMedium,
              fontSize: 14,
              color: Color(0xFF1F2A30),
            ),
            decoration: _decoration.copyWith(hintText: 'Enter policy name'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
        ),
        _labelled(
          'Penalty on every Nth late mark (N)',
          _numberField(_p.lateMarksController, min: 1),
        ),
        _labelled(
          'Late mark penalty',
          _dropdown<LatePenalty>(
            value: _p.lateMarkPenalty,
            values: LatePenalty.values,
            label: (e) => e.label,
            onChanged: _p.setPenalty,
          ),
        ),
        _labelled(
          'Missed punch-out counts as',
          _dropdown<MissedPunch>(
            value: _p.missedPunchAs,
            values: MissedPunch.values,
            label: (e) => e.label,
            onChanged: _p.setMissedPunch,
          ),
        ),
        _labelled(
          'Overtime starts after shift end (minutes)',
          _numberField(_p.overtimeAfterController),
        ),
        _labelled(
          'Minimum overtime counted (minutes)',
          _numberField(_p.minOvertimeController),
        ),
        _labelled(
          'Full day measured on',
          _dropdown<FullDayBasis>(
            value: _p.fullDayBasis,
            values: FullDayBasis.values,
            label: (e) => e.label,
            onChanged: _p.setBasis,
          ),
        ),
        _check(
          'Early going counts as a late mark',
          _p.earlyGoingCountsAsLate,
          _p.setEarlyGoing,
        ),
        _check(
          'No punch on a working day = absent',
          _p.absentIfNoPunch,
          _p.setAbsentIfNoPunch,
        ),
        _check(
          'Weekly off between two absences is absent (sandwich)',
          _p.sandwichWeeklyOff,
          _p.setSandwich,
        ),
        _check('Default policy', _p.isDefault, _p.setDefault),
      ],
    );
  }

  Widget _labelled(String label, Widget field) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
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
        const SizedBox(height: 5),
        field,
      ],
    ),
  );

  InputDecoration get _decoration => InputDecoration(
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

  Widget _numberField(TextEditingController controller, {int min = 0}) {
    return TextFormField(
      controller: controller,
      readOnly: _p.isSaving,
      style: const TextStyle(
        fontFamily: FontFamily.poppinsMedium,
        fontSize: 14,
        color: Color(0xFF1F2A30),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _decoration,
      validator: (v) {
        final value = int.tryParse((v ?? '').trim());
        return value == null || value < min ? 'Enter $min or more' : null;
      },
    );
  }

  Widget _dropdown<T>({
    required T value,
    required List<T> values,
    required String Function(T) label,
    required void Function(T) onChanged,
  }) {
    return InputDecorator(
      decoration: _decoration.copyWith(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: Colors.white,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsMedium,
            fontSize: 14,
            color: Color(0xFF1F2A30),
          ),
          items: [
            for (final v in values)
              DropdownMenuItem<T>(
                value: v,
                child: Text(
                  label(v),
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsMedium,
                    fontSize: 14,
                    color: Color(0xFF1F2A30),
                  ),
                ),
              ),
          ],
          onChanged: _p.isSaving
              ? null
              : (v) {
                  if (v != null) onChanged(v);
                },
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

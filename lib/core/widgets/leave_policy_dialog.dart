import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../screens/company_setting/providers/leave_policy_provider.dart';

const _fieldStyle = TextStyle(
  fontFamily: 'Inter_Medium',
  fontSize: 14,
  color: Color(0xFF1F2A30),
);

/// Kholne se pehle `provider.initForm(type)` call hona chahiye.
class LeaveTypeFormDialog extends StatefulWidget {
  const LeaveTypeFormDialog({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final LeavePolicyProvider provider;
  final bool isEdit;

  @override
  State<LeaveTypeFormDialog> createState() => _LeaveTypeFormDialogState();
}

class _LeaveTypeFormDialogState extends State<LeaveTypeFormDialog> {
  final _formKey = GlobalKey<FormState>();

  LeavePolicyProvider get _p => widget.provider;

  static const _flagLabels = {
    'isPaid': 'Paid',
    'isActive': 'Active',
    'prorateForJoiners': 'Prorate joiners',
    'probationAllowed': 'Allowed in probation',
    'allowHalfDay': 'Allow half day',
    'allowNegativeBalance': 'Allow negative balance',
    'carryForward': 'Carry forward',
    'encashable': 'Encashable',
    'lapseAtYearEnd': 'Lapse at year end',
    'isCompOff': 'Compensatory off',
    'countWeeklyOffsInBetween': 'Count weekly offs in between (sandwich)',
    'countHolidaysInBetween': 'Count holidays in between (sandwich)',
  };

  Future<void> _save() async {
    if (_p.isSaving) return;
    if (!_formKey.currentState!.validate()) {
      _error('Please check the highlighted fields');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();

    final error = await _p.save();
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
      builder: (context, _) => PopScope(
        canPop: !_p.isSaving,
        child: Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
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
                        widget.isEdit ? 'Edit leave type' : 'New leave type',
                        style: const TextStyle(
                          fontFamily: 'Inter_Bold',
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
        _row(
          _labelled('Name', _textField(_p.nameController)),
          _labelled('Code', _textField(_p.codeController, caps: true)),
        ),
        _row(
          _labelled(
            'Accrual',
            _dropdown(
              value: _p.accrualType,
              values: {
                ...LeavePolicyProvider.accrualTypes,
                _p.accrualType,
              }.toList(),
              onChanged: (v) => _p.setAccrualType(v!),
            ),
          ),
          _number('Accrual amount (days)', 'accrualAmount'),
        ),
        _row(
          _number('Annual quota', 'annualQuota'),
          _number('Waiting days after join', 'waitingDaysAfterJoin',
              whole: true),
        ),
        _row(
          _number('Notice days', 'noticeDays', whole: true),
          _number('Min days / request', 'minPerRequest'),
        ),
        _row(
          _number('Max days / request', 'maxPerRequest'),
          _number('Attachment required after N days',
              'documentRequiredAfterDays',
              whole: true),
        ),
        _row(
          _number('Max negative balance', 'maxNegative'),
          _number('Max carry forward', 'maxCarryForward'),
        ),
        _row(
          _number('Max encashable', 'maxEncashable'),
          _number('Comp-off expiry (days)', 'compOffExpiryDays', whole: true),
        ),
        _labelled(
          'Applicable gender',
          _dropdown(
            value: _p.applicableGender,
            values: {
              null,
              ...LeavePolicyProvider.genders,
              _p.applicableGender,
            }.toList(),
            onChanged: _p.setGender,
          ),
        ),
        const SizedBox(height: 14),
        _heading('Employment types'),
        const SizedBox(height: 2),
        for (int i = 0; i < LeavePolicyProvider.employmentTypes.length; i += 2)
          _row(
            _check(
              LeavePolicyProvider.employmentTypes[i],
              _p.selectedEmploymentTypes.contains(
                LeavePolicyProvider.employmentTypes[i],
              ),
              (v) => _p.toggleEmploymentType(
                LeavePolicyProvider.employmentTypes[i],
                v,
              ),
            ),
            i + 1 < LeavePolicyProvider.employmentTypes.length
                ? _check(
                    LeavePolicyProvider.employmentTypes[i + 1],
                    _p.selectedEmploymentTypes.contains(
                      LeavePolicyProvider.employmentTypes[i + 1],
                    ),
                    (v) => _p.toggleEmploymentType(
                      LeavePolicyProvider.employmentTypes[i + 1],
                      v,
                    ),
                  )
                : const SizedBox(),
          ),
        const Divider(),
        for (final flag in _flagLabels.entries)
          _check(
            flag.value,
            _p.flags[flag.key]!,
            (v) => _p.setFlag(flag.key, v),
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

  Widget _heading(String text) => Text(
        text,
        style: const TextStyle(
          fontFamily: 'Inter_SemiBold',
          fontSize: 12,
          color: Color(0xFF1F2A30),
        ),
      );

  Widget _labelled(String label, Widget field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: _heading(label),
            ),
          ),
          const SizedBox(height: 5),
          field,
        ],
      );

  InputDecoration get _decoration => InputDecoration(
        isDense: true,
        errorMaxLines: 2,
        filled: true,
        fillColor: const Color(0xFFF5F8F7),
        errorStyle: const TextStyle(
          fontFamily: 'Inter_Regular',
          fontSize: 12,
          color: AppColors.danger,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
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

  Widget _textField(TextEditingController controller, {bool caps = false}) {
    return TextFormField(
      controller: controller,
      readOnly: _p.isSaving,
      style: _fieldStyle,
      textCapitalization:
          caps ? TextCapitalization.characters : TextCapitalization.words,
      decoration: _decoration,
      validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
    );
  }

  Widget _number(String label, String key, {bool whole = false}) {
    final required = LeavePolicyProvider.requiredNumbers.containsKey(key);

    return _labelled(
      label,
      TextFormField(
        controller: _p.numbers[key],
        readOnly: _p.isSaving,
        style: _fieldStyle,
        keyboardType: TextInputType.numberWithOptions(decimal: !whole),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            RegExp(whole ? r'[0-9]' : r'[0-9.]'),
          ),
        ],
        decoration: _decoration,
        validator: (v) {
          final text = (v ?? '').trim();
          if (text.isEmpty) return required ? 'Required' : null;
          return double.tryParse(text) == null ? 'Invalid number' : null;
        },
      ),
    );
  }

  Widget _dropdown({
    required String? value,
    required List<String?> values,
    required void Function(String?) onChanged,
  }) {
    return InputDecorator(
      decoration: _decoration.copyWith(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 2,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: value,
          isExpanded: true,
          dropdownColor: Colors.white,
          style: _fieldStyle.copyWith(fontSize: 13),
          items: [
            for (final v in values)
              DropdownMenuItem<String?>(
                value: v,
                child: Text(
                  v?.replaceAll('_', ' ') ?? 'Any',
                  overflow: TextOverflow.ellipsis,
                  style: _fieldStyle.copyWith(fontSize: 13),
                ),
              ),
          ],
          onChanged: _p.isSaving ? null : onChanged,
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
          fontFamily: 'Inter_Medium',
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
              onPressed:
                  _p.isSaving ? null : () => Navigator.pop(context, false),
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
                style: TextStyle(fontFamily: 'Inter_SemiBold', fontSize: 14),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.appColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    AppColors.appColor.withValues(alpha: 0.6),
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
                        fontFamily: 'Inter_SemiBold',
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

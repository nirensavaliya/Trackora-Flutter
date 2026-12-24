import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../screens/company_setting/providers/payroll_setting_provider.dart';

const _fieldStyle = TextStyle(
  fontFamily: 'Inter_Medium',
  fontSize: 13,
  color: Color(0xFF1F2A30),
);

InputDecoration _fieldDecoration() => InputDecoration(
      isDense: true,
      errorMaxLines: 2,
      filled: true,
      fillColor: const Color(0xFFF5F8F7),
      errorStyle: const TextStyle(
        fontFamily: 'Inter_Regular',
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

/// Kholne se pehle `provider.initForm(component)` call hona chahiye.
class PayrollComponentDialog extends StatefulWidget {
  const PayrollComponentDialog({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final SalaryComponentProvider provider;
  final bool isEdit;

  @override
  State<PayrollComponentDialog> createState() => _PayrollComponentDialogState();
}

class _PayrollComponentDialogState extends State<PayrollComponentDialog> {
  final _formKey = GlobalKey<FormState>();

  SalaryComponentProvider get _p => widget.provider;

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
                        widget.isEdit ? 'Edit component' : 'Add component',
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
    final balancing = _p.calc == 'BALANCING';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(
          _labelled('Name', _textField(_p.nameController)),
          _labelled('Code', _textField(_p.codeController, caps: true)),
        ),
        _row(
          _labelled(
            'Type',
            _dropdown(
              value: _p.type,
              values: {
                ...SalaryComponentProvider.types,
                _p.type,
              }.toList(),
              onChanged: _p.setType,
            ),
          ),
          _labelled(
            'Calc',
            _dropdown(
              value: _p.calc,
              values: {
                ...SalaryComponentProvider.calcs,
                _p.calc,
              }.toList(),
              onChanged: _p.setCalc,
            ),
          ),
        ),
        _row(
          _labelled(
            'Value',
            TextFormField(
              controller: _p.valueController,
              readOnly: _p.isSaving || balancing,
              style: _fieldStyle,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: _fieldDecoration(),
              validator: (v) =>
                  num.tryParse((v ?? '').trim()) == null ? 'Required' : null,
            ),
          ),
          _labelled(
            'Order',
            TextFormField(
              controller: _p.orderController,
              readOnly: _p.isSaving,
              style: _fieldStyle,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _fieldDecoration(),
              validator: (v) =>
                  int.tryParse((v ?? '').trim()) == null ? 'Required' : null,
            ),
          ),
        ),
        _check('Part of PF wage', _p.partOfPf, _p.setPf),
        _check('Part of ESI wage', _p.partOfEsi, _p.setEsi),
        _check('Prorate by attendance', _p.prorate, _p.setProrate),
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
            style: const TextStyle(
              fontFamily: 'Inter_SemiBold',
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
      textCapitalization:
          caps ? TextCapitalization.characters : TextCapitalization.words,
      decoration: _fieldDecoration(),
      validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
    );
  }

  Widget _dropdown({
    required String value,
    required List<String> values,
    required void Function(String) onChanged,
  }) {
    return InputDecorator(
      decoration: _fieldDecoration().copyWith(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: Colors.white,
          style: _fieldStyle,
          items: [
            for (final v in values)
              DropdownMenuItem(
                value: v,
                child: Text(
                  v,
                  overflow: TextOverflow.ellipsis,
                  style: _fieldStyle,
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

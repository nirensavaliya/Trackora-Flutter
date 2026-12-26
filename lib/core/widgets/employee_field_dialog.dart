import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../screens/company_setting/providers/employee_field_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class CustomFieldDialog extends StatefulWidget {
  const CustomFieldDialog({super.key, required this.provider});
  final EmployeeFieldProvider provider;

  @override
  State<CustomFieldDialog> createState() => _CustomFieldDialogState();
}

class _CustomFieldDialogState extends State<CustomFieldDialog> {
  final _formKey = GlobalKey<FormState>();
  EmployeeFieldProvider get p => widget.provider;

  static const _text = TextStyle(
    fontFamily: FontFamily.poppinsMedium,
    fontSize: 13,
    color: Color(0xFF1F2A30),
  );

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    final message = await p.save();
    if (!mounted) return;
    if (message == null) {
      Navigator.pop(context, true);
    } else {
      Fluttertoast.showToast(msg: message, backgroundColor: AppColors.danger);
    }
  }

  InputDecoration get _decoration {
    OutlineInputBorder line(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );
    final grey = AppColors.textGrey.withValues(alpha: 0.25);
    return InputDecoration(
      isDense: true,
      border: line(grey),
      enabledBorder: line(grey),
      disabledBorder: line(grey),
      focusedBorder: line(AppColors.appColor),
      errorBorder: line(AppColors.danger),
      focusedErrorBorder: line(AppColors.danger),
    );
  }

  Widget _labeled(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _text.copyWith(fontFamily: FontFamily.poppinsSemiBold),
        ),
        const SizedBox(height: 6),
        child,
      ],
    ),
  );

  Widget _check(String label, bool value, ValueChanged<bool?> onChanged) =>
      CheckboxListTile(
        value: value,
        onChanged: onChanged,
        title: Text(label, style: _text),
        activeColor: AppColors.appColor,
        dense: true,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
      );

  @override
  Widget build(BuildContext context) {
    final isEdit = p.editing != null;
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListenableBuilder(
        listenable: p,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Edit field' : 'Add field',
                  style: _text.copyWith(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 14),
                _labeled(
                  'Label',
                  TextFormField(
                    controller: p.labelController,
                    style: _text,
                    decoration: _decoration,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Required' : null,
                  ),
                ),
                _labeled(
                  'Key (a-z, 0-9, _)',
                  TextFormField(
                    controller: p.keyController,
                    enabled: !isEdit,
                    style: _text,
                    decoration: _decoration,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[a-z0-9_]')),
                    ],
                    validator: (v) => (v ?? '').isEmpty ? 'Required' : null,
                  ),
                ),
                _labeled(
                  'Type',
                  DropdownButtonFormField<String>(
                    initialValue: p.type,
                    isExpanded: true,
                    style: _text,
                    dropdownColor: Colors.white,
                    decoration: _decoration,
                    items: [
                      for (final t in {...EmployeeFieldProvider.types, p.type})
                        DropdownMenuItem(value: t, child: Text(t)),
                    ],
                    onChanged: isEdit ? null : (v) => p.update(type: v),
                  ),
                ),
                if (p.type == 'SELECT')
                  _labeled(
                    'Options (comma separated)',
                    TextFormField(
                      controller: p.optionsController,
                      style: _text,
                      decoration: _decoration,
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                _check(
                  'Required',
                  p.isRequired,
                  (v) => p.update(isRequired: v),
                ),
                _check(
                  'Visible to the employee',
                  p.visible,
                  (v) => p.update(visible: v),
                ),
                _check(
                  'Employee can ask to change it (needs approval)',
                  p.editable,
                  (v) => p.update(editable: v),
                ),
                if (isEdit)
                  _check('Active', p.isActive, (v) => p.update(isActive: v)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: p.isSaving
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: _text.copyWith(color: AppColors.textGrey),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.appColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: p.isSaving ? null : _save,
                      child: Text(
                        p.isSaving ? 'Saving…' : 'Save',
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

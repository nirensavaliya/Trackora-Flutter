import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../../screens/company_setting/providers/letter_template_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class LetterTemplateDialog extends StatefulWidget {
  const LetterTemplateDialog({super.key, required this.provider});
  final LetterTemplateProvider provider;

  @override
  State<LetterTemplateDialog> createState() => _LetterTemplateDialogState();
}

class _LetterTemplateDialogState extends State<LetterTemplateDialog> {
  final _formKey = GlobalKey<FormState>();
  LetterTemplateProvider get p => widget.provider;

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
      focusedBorder: line(AppColors.appColor),
      errorBorder: line(AppColors.danger),
      focusedErrorBorder: line(AppColors.danger),
    );
  }

  static const _text = TextStyle(
    fontFamily: FontFamily.poppinsMedium,
    fontSize: 13,
    color: Color(0xFF1F2A30),
  );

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

  Widget _input(
    String label,
    TextEditingController c, {
    bool required = false,
    int lines = 1,
  }) => _labeled(
    label,
    TextFormField(
      controller: c,
      style: _text,
      minLines: lines,
      maxLines: lines == 1 ? 1 : 14,
      decoration: _decoration,
      validator: required
          ? (v) => (v ?? '').trim().isEmpty ? 'Required' : null
          : null,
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
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListenableBuilder(
        listenable: p,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.editing == null ? 'Add template' : 'Edit template',
                  style: _text.copyWith(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _input('Name', p.nameController, required: true),
                        _labeled(
                          'Type',
                          DropdownButtonFormField<String>(
                            initialValue: p.type,
                            isExpanded: true,
                            style: _text,
                            dropdownColor: Colors.white,
                            decoration: _decoration,
                            items: [
                              for (final t in {
                                ...LetterTemplateProvider.types,
                                p.type,
                              })
                                DropdownMenuItem(value: t, child: Text(t)),
                            ],
                            onChanged: (v) => p.update(type: v),
                          ),
                        ),
                        _input('Signatory name', p.signatoryNameController),
                        _input('Signatory title', p.signatoryTitleController),
                        _input(
                          'Letter text',
                          p.bodyController,
                          required: true,
                          lines: 8,
                        ),
                        Text(
                          'Placeholders (tap to insert)',
                          style: _text.copyWith(color: AppColors.textGrey),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final key in p.placeholders)
                              ActionChip(
                                label: Text(
                                  key,
                                  style: _text.copyWith(fontSize: 11),
                                ),
                                backgroundColor: AppColors.appColor.withValues(
                                  alpha: 0.08,
                                ),
                                side: BorderSide.none,
                                onPressed: () => p.insertPlaceholder(key),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _check(
                          'Print company name and logo on top',
                          p.letterhead,
                          (v) => p.update(letterhead: v),
                        ),
                        _check(
                          'Employee must accept it ("I have read and accept")',
                          p.requiresAck,
                          (v) => p.update(requiresAck: v),
                        ),
                        if (p.editing != null)
                          _check(
                            'Active',
                            p.isActive,
                            (v) => p.update(isActive: v),
                          ),
                      ],
                    ),
                  ),
                ),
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

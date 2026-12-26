import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';

import '../../../data/models/relatives_model.dart';
import '../Provider/relatives_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

TextStyle _text(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = AppColors.title,
}) => TextStyle(
  fontFamily: FontFamily.interFor(weight),
  fontSize: size,
  fontWeight: weight,
  color: color,
);

void _toast(String message, {bool error = false}) {
  Fluttertoast.showToast(
    msg: message,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
    backgroundColor: error ? AppColors.danger : AppColors.appColor,
    textColor: Colors.white,
  );
}

class RelativeView extends StatefulWidget {
  const RelativeView({super.key});

  @override
  State<RelativeView> createState() => _RelativeViewState();
}

class _RelativeViewState extends State<RelativeView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RelativeProvider>().load();
    });
  }

  Future<void> _openDialog([Relative? relative]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RelativeDialog(relative: relative),
    );
    if (saved == true && mounted) {
      _toast(relative == null ? 'Relative added' : 'Relative updated');
    }
  }

  Future<void> _delete(Relative r) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete relative',
      message: 'Delete ${r.name}? This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (confirmed != true || !mounted) return;
    final error = await context.read<RelativeProvider>().delete(r.id);
    if (!mounted) return;
    _toast(error ?? 'Relative deleted', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RelativeProvider>();
    final busy = provider.isLoading || provider.isSaving || provider.isDeleting;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Relatives',
        showAction: false,
        onTap: null,
      ),
      body: Stack(
        children: [
          if (provider.errorMessage != null && provider.relatives.isEmpty)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    provider.errorMessage!,
                    textAlign: TextAlign.center,
                    style: _text(14, weight: FontWeight.w600),
                  ),
                  TextButton(
                    onPressed: provider.load,
                    child: Text(
                      'Try again',
                      style: _text(
                        14,
                        weight: FontWeight.w700,
                        color: AppColors.appColor,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header(busy),
                const SizedBox(height: 12),
                if (provider.relatives.isEmpty && !provider.isLoading)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'No relatives added yet',
                      style: _text(13, color: AppColors.muted),
                    ),
                  )
                else
                  for (var i = 0; i < provider.relatives.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _card(provider.relatives[i], busy),
                  ],
              ],
            ),
          if (busy) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _header(bool busy) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.appColor.withValues(alpha: 0.1),
            child: const Icon(
              Icons.people_outline_rounded,
              color: AppColors.appColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Relatives', style: _text(16, weight: FontWeight.w800)),
                Text(
                  'People you want on record',
                  style: _text(12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: busy ? null : _openDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.appColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Add',
                style: _text(14, weight: FontWeight.w800, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Relative r, bool busy) {
    final details = [
      ('Contact', r.contactNo),
      ('Occupation', r.occupation),
      ('City', r.city),
      ('Address', r.address),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.appColor.withValues(alpha: 0.1),
                child: Text(
                  r.name.trim().isEmpty ? '?' : r.name.trim()[0].toUpperCase(),
                  style: _text(
                    15,
                    weight: FontWeight.w800,
                    color: AppColors.appColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name.trim().isEmpty ? 'Relative' : r.name,
                      style: _text(16, weight: FontWeight.w800),
                    ),
                    if (r.relation.trim().isNotEmpty)
                      Text(
                        r.relation,
                        style: _text(
                          12,
                          weight: FontWeight.w700,
                          color: AppColors.appColor,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (details.any((item) => item.$2.trim().isNotEmpty)) ...[
            const Divider(height: 24, color: AppColors.border),
            for (final item in details)
              if (item.$2.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 92,
                        child: Text(
                          item.$1,
                          style: _text(
                            12,
                            weight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          item.$2,
                          style: _text(13, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : () => _openDialog(r),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.appColor,
                    side: const BorderSide(color: AppColors.appColor),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Edit',
                    style: _text(
                      13,
                      weight: FontWeight.w800,
                      color: AppColors.appColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : () => _delete(r),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Delete',
                    style: _text(
                      13,
                      weight: FontWeight.w800,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RelativeDialog extends StatefulWidget {
  const _RelativeDialog({this.relative});

  final Relative? relative;

  @override
  State<_RelativeDialog> createState() => _RelativeDialogState();
}

class _RelativeDialogState extends State<_RelativeDialog> {
  late final Relative _old = widget.relative ?? const Relative();
  late final _name = TextEditingController(text: _old.name);
  late final _relation = TextEditingController(text: _old.relation);
  late final _contact = TextEditingController(text: _old.contactNo);
  late final _occupation = TextEditingController(text: _old.occupation);
  late final _city = TextEditingController(text: _old.city);
  late final _address = TextEditingController(text: _old.address);
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _name,
      _relation,
      _contact,
      _occupation,
      _city,
      _address,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter name');
      return;
    }
    final error = await context.read<RelativeProvider>().save(
      Relative(
        id: _old.id,
        name: _name.text.trim(),
        relation: _relation.text.trim(),
        contactNo: _contact.text.trim(),
        occupation: _occupation.text.trim(),
        city: _city.text.trim(),
        address: _address.text.trim(),
      ),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<RelativeProvider>().isSaving;

    return AppDialogShell(
      title: widget.relative == null ? 'Add Relative' : 'Edit Relative',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field('Name', _name, saving),
          _field('Relation', _relation, saving),
          _field('Contact', _contact, saving, keyboard: TextInputType.phone),
          _field('Occupation', _occupation, saving),
          _field('City', _city, saving),
          _field('Address', _address, saving, lines: 2),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: _text(12, color: AppColors.danger)),
            ),
          AppDialogActions(
            primaryLabel: 'Save',
            busy: saving,
            onPrimary: _save,
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    bool saving, {
    TextInputType? keyboard,
    int lines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            enabled: !saving,
            keyboardType: keyboard,
            minLines: lines,
            maxLines: lines,
            style: _text(14),
            decoration: appDialogFieldDecoration(
              hint: 'Enter ${label.toLowerCase()}',
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/experience_model.dart';
import 'package:trackora/screens/Setting/Provider/experience_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class ExperienceView extends StatefulWidget {
  const ExperienceView({super.key});

  @override
  State<ExperienceView> createState() => _ExperienceViewState();
}

class _ExperienceViewState extends State<ExperienceView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ExperienceProvider>().load();
    });
  }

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

  Future<void> _openDialog([ExperienceRecord? record]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ExperienceDialog(record: record),
    );
    if (saved == true && mounted) {
      _toast(record == null ? 'Experience added' : 'Experience updated');
    }
  }

  Future<void> _delete(ExperienceRecord record) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete experience',
      message: 'Are you sure you want to delete this experience record?',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (confirmed != true || !mounted) return;

    final error = await context.read<ExperienceProvider>().delete(record.id);
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Experience deleted');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExperienceProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Experience',
        showAction: false,
        onTap: null,
      ),
      body: Stack(
        children: [
          if (provider.errorMessage != null && provider.records.isEmpty)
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
                Container(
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
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.appColor.withValues(
                              alpha: 0.1,
                            ),
                            child: const Icon(
                              Icons.work_outline_rounded,
                              color: AppColors.appColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Experience',
                                  style: _text(16, weight: FontWeight.w800),
                                ),
                                Text(
                                  'Past companies and roles',
                                  style: _text(12, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: provider.isSaving
                                  ? null
                                  : () => _openDialog(),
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
                                style: _text(
                                  14,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 28, color: AppColors.border),
                      if (provider.records.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'No experience added yet',
                            style: _text(13, color: AppColors.muted),
                          ),
                        )
                      else
                        for (var i = 0; i < provider.records.length; i++) ...[
                          if (i > 0) const SizedBox(height: 16),
                          _record(provider, provider.records[i]),
                        ],
                    ],
                  ),
                ),
              ],
            ),
          if (provider.isLoading || provider.isSaving || provider.isDeleting)
            const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _record(ExperienceProvider provider, ExperienceRecord record) {
    final title = record.designation.trim().isEmpty
        ? record.companyName
        : '${record.companyName} — ${record.designation}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: AppColors.appColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _text(14, weight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'From: ${record.fromDate}  ·  To: ${record.toDate}',
                style: _text(12, color: AppColors.muted),
              ),
              if (record.address.trim().isNotEmpty)
                Text(
                  'Address: ${record.address}',
                  style: _text(12, color: AppColors.muted),
                ),
              if (record.leavingReason.trim().isNotEmpty)
                Text(
                  'Leaving reason: ${record.leavingReason}',
                  style: _text(12, color: AppColors.muted),
                ),
              Row(
                children: [
                  TextButton(
                    onPressed: provider.isSaving
                        ? null
                        : () => _openDialog(record),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.appColor,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                  const SizedBox(width: 16),
                  TextButton(
                    onPressed: provider.isDeleting
                        ? null
                        : () => _delete(record),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.appColor,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Delete',
                      style: _text(
                        13,
                        weight: FontWeight.w800,
                        color: AppColors.appColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExperienceDialog extends StatefulWidget {
  const _ExperienceDialog({this.record});

  final ExperienceRecord? record;

  @override
  State<_ExperienceDialog> createState() => _ExperienceDialogState();
}

class _ExperienceDialogState extends State<_ExperienceDialog> {
  late final TextEditingController _company;
  late final TextEditingController _designation;
  late final TextEditingController _address;
  late final TextEditingController _reason;
  late String _fromDate;
  late String _toDate;
  String? _error;

  bool get _editing => widget.record != null;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _company = TextEditingController(text: record?.companyName ?? '');
    _designation = TextEditingController(text: record?.designation ?? '');
    _address = TextEditingController(text: record?.address ?? '');
    _reason = TextEditingController(text: record?.leavingReason ?? '');
    _fromDate = record?.fromDate ?? '';
    _toDate = record?.toDate ?? '';
  }

  @override
  void dispose() {
    _company.dispose();
    _designation.dispose();
    _address.dispose();
    _reason.dispose();
    super.dispose();
  }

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

  String _apiDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<void> _pickDate({required bool from}) async {
    final current = from ? _fromDate : _toDate;
    final initial = DateTime.tryParse(current) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (from) {
        _fromDate = _apiDate(picked);
      } else {
        _toDate = _apiDate(picked);
      }
    });
  }

  Future<void> _save() async {
    if (_company.text.trim().isEmpty) {
      setState(() => _error = 'Enter company');
      return;
    }
    if (_designation.text.trim().isEmpty) {
      setState(() => _error = 'Enter designation');
      return;
    }
    if (_fromDate.isEmpty || _toDate.isEmpty) {
      setState(() => _error = 'Select from and to date');
      return;
    }
    if (_toDate.compareTo(_fromDate) < 0) {
      setState(() => _error = 'To date cannot be before from date');
      return;
    }
    if (_address.text.trim().isEmpty) {
      setState(() => _error = 'Enter address');
      return;
    }
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = 'Enter leaving reason');
      return;
    }

    final record = ExperienceRecord(
      id: widget.record?.id ?? '',
      companyName: _company.text,
      designation: _designation.text,
      fromDate: _fromDate,
      toDate: _toDate,
      address: _address.text,
      leavingReason: _reason.text,
    );
    final provider = context.read<ExperienceProvider>();
    final error = _editing
        ? await provider.update(record)
        : await provider.add(record);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<ExperienceProvider>().isSaving;

    return AppDialogShell(
      title: _editing ? 'Edit Experience' : 'Add Experience',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field('Company', 'Enter company', _company, saving),
          _field('Designation', 'Enter designation', _designation, saving),
          Row(
            children: [
              Expanded(child: _dateField('From date', _fromDate, saving, true)),
              const SizedBox(width: 8),
              Expanded(child: _dateField('To date', _toDate, saving, false)),
            ],
          ),
          _field('Address', 'Enter address', _address, saving, lines: 2),
          _field(
            'Leaving reason',
            'Enter leaving reason',
            _reason,
            saving,
            lines: 2,
          ),
          if (_error != null) ...[
            Text(
              _error!,
              style: _text(
                12,
                weight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 10),
          ],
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
    String hint,
    TextEditingController controller,
    bool saving, {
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
            minLines: lines,
            maxLines: lines,
            style: _text(14, weight: FontWeight.w600),
            decoration: appDialogFieldDecoration(
              hint: hint,
            ).copyWith(hintStyle: _text(13, color: AppColors.muted)),
          ),
        ],
      ),
    );
  }

  Widget _dateField(String label, String value, bool saving, bool from) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          InkWell(
            onTap: saving ? null : () => _pickDate(from: from),
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: appDialogFieldDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value.isEmpty ? 'Select date' : value,
                      style: _text(
                        13,
                        weight: FontWeight.w600,
                        color: value.isEmpty
                            ? AppColors.muted
                            : AppColors.title,
                      ),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

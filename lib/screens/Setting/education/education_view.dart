import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/education_model.dart';
import 'package:trackora/screens/Setting/Provider/education_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class EducationView extends StatefulWidget {
  const EducationView({super.key});

  @override
  State<EducationView> createState() => _EducationViewState();
}

class _EducationViewState extends State<EducationView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EducationProvider>().load();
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

  Future<void> _openAdd() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const _AddEducationDialog(),
    );
    if (saved == true && mounted) _toast('Education added');
  }

  Future<void> _delete(EducationRecord record) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete education',
      message: 'Are you sure you want to delete this education record?',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (confirmed != true || !mounted) return;

    final error = await context.read<EducationProvider>().delete(record.id);
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Education deleted');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EducationProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Education',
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
                              Icons.school_outlined,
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
                                  'Education',
                                  style: _text(16, weight: FontWeight.w800),
                                ),
                                Text(
                                  'Your qualifications and institutes',
                                  style: _text(12, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: provider.isSaving ? null : _openAdd,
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
                            'No education added yet',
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

  Widget _record(EducationProvider provider, EducationRecord record) {
    final qualification = provider.qualificationLabel(record.qualification);
    final title = record.institute.trim().isEmpty
        ? qualification
        : '$qualification — ${record.institute}';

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
              if (record.percentageOrGrade.trim().isNotEmpty)
                Text(
                  'Percentage / Grade: ${record.percentageOrGrade}',
                  style: _text(12, color: AppColors.muted),
                ),
              if (record.qualificationArea.trim().isNotEmpty)
                Text(
                  'Area / Branch: ${record.qualificationArea}',
                  style: _text(12, color: AppColors.muted),
                ),
              TextButton(
                onPressed: provider.isDeleting ? null : () => _delete(record),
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
        ),
      ],
    );
  }
}

class _AddEducationDialog extends StatefulWidget {
  const _AddEducationDialog();

  @override
  State<_AddEducationDialog> createState() => _AddEducationDialogState();
}

class _AddEducationDialogState extends State<_AddEducationDialog> {
  final _institute = TextEditingController();
  final _percentage = TextEditingController();
  final _area = TextEditingController();
  String? _qualification;
  String _fromDate = '';
  String _toDate = '';
  String? _error;

  @override
  void dispose() {
    _institute.dispose();
    _percentage.dispose();
    _area.dispose();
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
    final qualification = _qualification ?? '';
    if (qualification.isEmpty) {
      setState(() => _error = 'Select qualification');
      return;
    }
    if (_institute.text.trim().isEmpty) {
      setState(() => _error = 'Enter institute');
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
    if (_percentage.text.trim().isEmpty) {
      setState(() => _error = 'Enter percentage or grade');
      return;
    }
    if (_area.text.trim().isEmpty) {
      setState(() => _error = 'Enter area or branch');
      return;
    }

    final error = await context.read<EducationProvider>().add(
      EducationRecord(
        qualification: qualification,
        institute: _institute.text,
        fromDate: _fromDate,
        toDate: _toDate,
        percentageOrGrade: _percentage.text,
        qualificationArea: _area.text,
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
    final provider = context.watch<EducationProvider>();
    final saving = provider.isSaving;

    return AppDialogShell(
      title: 'Add Education',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Qualification', style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _qualification,
            isExpanded: true,
            hint: Text(
              'Select qualification',
              style: _text(13, color: AppColors.muted),
            ),
            style: _text(14, weight: FontWeight.w600),
            decoration: appDialogFieldDecoration(),
            items: [
              for (final option in EducationProvider.qualifications)
                DropdownMenuItem(value: option.id, child: Text(option.name)),
            ],
            onChanged: saving
                ? null
                : (value) => setState(() => _qualification = value),
          ),
          const SizedBox(height: 12),
          _field('Institute', 'Enter institute', _institute, saving),
          Row(
            children: [
              Expanded(child: _dateField('From date', _fromDate, saving, true)),
              const SizedBox(width: 8),
              Expanded(child: _dateField('To date', _toDate, saving, false)),
            ],
          ),
          _field(
            'Percentage / Grade',
            'Enter percentage or grade',
            _percentage,
            saving,
          ),
          _field('Area / Branch', 'Enter area or branch', _area, saving),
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
    bool saving,
  ) {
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

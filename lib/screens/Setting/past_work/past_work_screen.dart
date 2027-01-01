import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/App_Font.dart';

import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/past_work_model.dart';
import '../Provider/past_work_provider.dart';

class PastWorkScreen extends StatelessWidget {
  const PastWorkScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => PastWorkProvider()..fetch(),
    child: const _PastWorkView(),
  );
}

void _toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

void _openForm(BuildContext context, [PastWork? work]) {
  final provider = context.read<PastWorkProvider>();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => ChangeNotifierProvider.value(
      value: provider,
      child: AppDialogShell(
        title: work == null || work.id.isEmpty
            ? 'Add Past Work'
            : 'Edit Past Work',
        maxWidth: 560,
        child: _PastWorkForm(work: work ?? const PastWork()),
      ),
    ),
  );
}

class _PastWorkView extends StatelessWidget {
  const _PastWorkView();

  Future<void> _confirmDelete(BuildContext context, PastWork work) async {
    final provider = context.read<PastWorkProvider>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete experience?'),
        content: Text('Are you sure you want to delete ${work.companyName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final error = await provider.delete(work.id);

    if (context.mounted) {
      _toast(context, error ?? 'Experience deleted successfully');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PastWorkProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Past Employment',
        onTap: null,
        showAction: false,
        decorated: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Experience',
          style: TextStyle(fontFamily: FontFamily.poppinsBold, fontSize: 13),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.appColor,
        onRefresh: p.fetch,
        child: _body(context, p),
      ),
    );
  }

  Widget _body(BuildContext context, PastWorkProvider p) {
    if (p.isLoading && p.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (p.items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 140),
          Icon(
            Icons.work_history_outlined,
            size: 65,
            color: AppColors.appColor.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            p.loadError ?? 'No past employment added yet',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsBold,
              fontSize: 14,
              color: Color(0xFF344054),
            ),
          ),
          if (p.loadError != null)
            TextButton(onPressed: p.fetch, child: const Text('Try Again')),
          if (p.loadError == null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: TextButton.icon(
                  onPressed: () => _openForm(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Experience'),
                ),
              ),
            ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: p.items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, i) {
        final w = p.items[i];

        final dates = [
          PastWork.formatDate(w.fromDate),
          PastWork.formatDate(w.toDate),
        ].where((s) => s.isNotEmpty).join(' - ');

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: AppColors.textGrey.withValues(alpha: 0.13),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Company and designation
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        color: AppColors.appColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.business_outlined,
                        color: AppColors.appColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.designation.isEmpty
                                ? 'Untitled Role'
                                : w.designation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: FontFamily.poppinsBold,
                              fontSize: 13,
                              color: Color(0xFF1F2A30),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            w.companyName.isEmpty
                                ? 'Company not specified'
                                : w.companyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsRegular,
                              fontSize: 11,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 11),

                // Employment period
                if (dates.isNotEmpty)
                  _detailRow(
                    Icons.calendar_month_outlined,
                    'Employment Period',
                    dates,
                  ),

                if (w.address.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  _detailRow(Icons.location_on_outlined, 'Address', w.address),
                ],

                const SizedBox(height: 9),
                Divider(
                  height: 1,
                  color: AppColors.textGrey.withValues(alpha: 0.13),
                ),

                // Edit and Delete actions
                SizedBox(
                  height: 36,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => _openForm(context, w),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Edit'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.appColor,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(
                            fontFamily: FontFamily.poppinsBold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      TextButton.icon(
                        onPressed: p.deletingId == w.id
                            ? null
                            : () => _confirmDelete(context, w),
                        icon: p.deletingId == w.id
                            ? const SizedBox(
                                height: 13,
                                width: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_outline, size: 15),
                        label: const Text('Delete'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(
                            fontFamily: FontFamily.poppinsBold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.appColor),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 10,
                    color: AppColors.textGrey,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 11,
                    color: Color(0xFF344054),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PastWorkForm extends StatefulWidget {
  const _PastWorkForm({required this.work});

  final PastWork work;

  @override
  State<_PastWorkForm> createState() => _PastWorkFormState();
}

class _PastWorkFormState extends State<_PastWorkForm> {
  final _formKey = GlobalKey<FormState>();

  late final _company = TextEditingController(text: widget.work.companyName);
  late final _role = TextEditingController(text: widget.work.designation);
  late final _address = TextEditingController(text: widget.work.address);
  late final _reason = TextEditingController(text: widget.work.leavingReason);
  late final _from = TextEditingController(
    text: PastWork.formatDate(widget.work.fromDate),
  );
  late final _to = TextEditingController(
    text: PastWork.formatDate(widget.work.toDate),
  );

  @override
  void dispose() {
    for (final c in [_company, _role, _address, _reason, _from, _to]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime? _parseDate(String value) {
    final text = value.trim();

    if (text.isEmpty) return null;

    // Supports dd/MM/yyyy format.
    final parts = text.split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);

      if (day != null && month != null && year != null) {
        try {
          final date = DateTime(year, month, day);

          if (date.day == day && date.month == month && date.year == year) {
            return date;
          }
        } catch (_) {
          return null;
        }
      }
    }

    return DateTime.tryParse(text);
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final first = DateTime(1950);
    final today = DateUtils.dateOnly(DateTime.now());

    var initial = _parseDate(controller.text) ?? today;

    if (initial.isAfter(today)) initial = today;
    if (initial.isBefore(first)) initial = first;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: today,
    );

    if (picked != null && mounted) {
      controller.text =
          '${picked.day.toString().padLeft(2, '0')}/'
          '${picked.month.toString().padLeft(2, '0')}/'
          '${picked.year}';
    }
  }

  String? _required(String? value) {
    return (value ?? '').trim().isEmpty ? 'Required' : null;
  }

  String? _validateDate(String? value, {bool isEnd = false}) {
    final date = _parseDate(value ?? '');

    if (date == null) return 'Enter a valid date';

    final today = DateUtils.dateOnly(DateTime.now());

    if (date.isAfter(today)) {
      return 'Cannot be in the future';
    }

    final from = _parseDate(_from.text);

    if (isEnd && from != null && date.isBefore(from)) {
      return 'Must be on or after start date';
    }

    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final error = await context.read<PastWorkProvider>().save(
      PastWork(
        id: widget.work.id,
        companyName: _company.text.trim(),
        designation: _role.text.trim(),
        fromDate: _parseDate(_from.text),
        toDate: _parseDate(_to.text),
        address: _address.text.trim(),
        leavingReason: _reason.text.trim(),
      ),
    );

    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop();
      _toast(context, 'Saved successfully');
    } else {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(content: Text(error)),
      );
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    bool isDate = false,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDialogLabel(label),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          validator: validator,
          readOnly: isDate,
          onTap: isDate ? () => _pickDate(controller) : null,
          maxLines: maxLines,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 13,
            color: Color(0xFF263238),
          ),
          decoration:
              appDialogFieldDecoration(
                hint: isDate ? 'dd/mm/yyyy' : null,
              ).copyWith(
                suffixIcon: isDate
                    ? const Icon(
                        Icons.calendar_today_outlined,
                        size: 17,
                        color: Color(0xFF263238),
                      )
                    : null,
                errorStyle: const TextStyle(fontSize: 10),
              ),
        ),
      ],
    );
  }

  Widget _fieldPair(Widget first, Widget second, double width) {
    if (width < 440) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: 14), second],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 18),
        Expanded(child: second),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<PastWorkProvider>().isSaving;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _fieldPair(
                _field('Company', _company, validator: _required),
                _field('Designation', _role, validator: _required),
                constraints.maxWidth,
              ),

              const SizedBox(height: 16),

              _fieldPair(
                _field('From', _from, isDate: true, validator: _validateDate),
                _field(
                  'To',
                  _to,
                  isDate: true,
                  validator: (value) => _validateDate(value, isEnd: true),
                ),
                constraints.maxWidth,
              ),

              const SizedBox(height: 16),

              _fieldPair(
                _field('Address', _address),
                _field('Leaving Reason', _reason),
                constraints.maxWidth,
              ),

              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF315E56),
                      side: const BorderSide(color: Color(0xFFE0E7E5)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 12,
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  ElevatedButton(
                    onPressed: saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.appColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: saving
                        ? const SizedBox(
                            height: 17,
                            width: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsBold,
                              fontSize: 12,
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

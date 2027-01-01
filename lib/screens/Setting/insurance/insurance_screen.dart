import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/App_Font.dart';

import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/insurance_model.dart';
import '../Provider/insurance_provider.dart';

class InsuranceScreen extends StatelessWidget {
  const InsuranceScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => InsuranceProvider()..fetch(),
    child: const _InsuranceView(),
  );
}

void _toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

void _openForm(BuildContext context, [Insurance? item]) {
  final provider = context.read<InsuranceProvider>();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => ChangeNotifierProvider.value(
      value: provider,
      child: AppDialogShell(
        title: item == null || item.id.isEmpty
            ? 'Add Insurance'
            : 'Edit Insurance',
        maxWidth: 560,
        child: _InsuranceForm(item: item ?? const Insurance()),
      ),
    ),
  );
}

class _InsuranceView extends StatelessWidget {
  const _InsuranceView();

  Future<void> _confirmDelete(BuildContext context, Insurance item) async {
    final provider = context.read<InsuranceProvider>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete insurance?'),
        content: Text(
          item.policyNo.isEmpty
              ? 'This record will be removed.'
              : 'Policy ${item.policyNo} will be removed.',
        ),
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

    final error = await provider.delete(item.id);

    if (context.mounted) {
      _toast(context, error ?? 'Insurance deleted successfully');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<InsuranceProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Insurance',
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
          'Add Insurance',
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

  Widget _body(BuildContext context, InsuranceProvider p) {
    if (p.isLoading && p.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (p.items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 140),
          Icon(
            Icons.health_and_safety_outlined,
            size: 65,
            color: AppColors.appColor.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            p.loadError ?? 'No insurance policies added yet',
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
                  label: const Text('Add Insurance'),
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
        final item = p.items[i];

        final dates = [
          Insurance.formatDate(item.issueDate),
          Insurance.formatDate(item.expiryDate),
        ].where((s) => s.isNotEmpty).join(' - ');

        final insuredDetails = [
          item.insuredName,
          item.relation,
        ].where((s) => s.isNotEmpty).join(', ');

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
                // Insurance type and provider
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
                        Icons.health_and_safety_outlined,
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
                            item.type.isEmpty ? 'Untitled Policy' : item.type,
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
                            item.provider.isEmpty
                                ? 'Provider not specified'
                                : item.provider,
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

                if (item.policyNo.isNotEmpty)
                  _detailRow(
                    Icons.confirmation_number_outlined,
                    'Policy Number',
                    item.policyNo,
                  ),

                if (insuredDetails.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  _detailRow(
                    Icons.person_outline,
                    'Insured Person',
                    insuredDetails,
                  ),
                ],

                if (item.amount != null) ...[
                  const SizedBox(height: 7),
                  _detailRow(
                    Icons.currency_rupee,
                    'Insured Amount',
                    item.amount.toString(),
                  ),
                ],

                if (dates.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  _detailRow(
                    Icons.calendar_month_outlined,
                    'Policy Period',
                    dates,
                  ),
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
                        onPressed: () => _openForm(context, item),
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
                        onPressed: p.deletingId == item.id
                            ? null
                            : () => _confirmDelete(context, item),
                        icon: p.deletingId == item.id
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

class _InsuranceForm extends StatefulWidget {
  const _InsuranceForm({required this.item});

  final Insurance item;

  @override
  State<_InsuranceForm> createState() => _InsuranceFormState();
}

class _InsuranceFormState extends State<_InsuranceForm> {
  final _formKey = GlobalKey<FormState>();

  late final _name = TextEditingController(text: widget.item.insuredName);

  late final _relation = TextEditingController(text: widget.item.relation);

  late final _type = TextEditingController(text: widget.item.type);

  late final _provider = TextEditingController(text: widget.item.provider);

  late final _policy = TextEditingController(text: widget.item.policyNo);

  late final _amount = TextEditingController(
    text: widget.item.amount?.toString() ?? '',
  );

  late final _issue = TextEditingController(
    text: Insurance.formatDate(widget.item.issueDate),
  );

  late final _expiry = TextEditingController(
    text: Insurance.formatDate(widget.item.expiryDate),
  );

  @override
  void dispose() {
    for (final c in [
      _name,
      _relation,
      _type,
      _provider,
      _policy,
      _amount,
      _issue,
      _expiry,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime? _parseDate(String value) {
    final text = value.trim();

    if (text.isEmpty) return null;

    final parts = text.split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);

      if (day != null && month != null && year != null) {
        final date = DateTime(year, month, day);

        if (date.day == day && date.month == month && date.year == year) {
          return date;
        }
      }
    }

    return DateTime.tryParse(text);
  }

  Future<void> _pickDate(
    TextEditingController controller, {
    required bool allowFuture,
  }) async {
    final first = DateTime(1950);
    final today = DateUtils.dateOnly(DateTime.now());
    final last = allowFuture ? DateTime(2100) : today;

    var initial = _parseDate(controller.text) ?? today;

    if (initial.isAfter(last)) initial = last;
    if (initial.isBefore(first)) initial = first;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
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

  String? _validateAmount(String? value) {
    final amount = num.tryParse((value ?? '').trim());

    return amount == null || !amount.isFinite || amount <= 0
        ? 'Enter an amount above 0'
        : null;
  }

  String? _validateIssue(String? value) {
    final date = _parseDate(value ?? '');

    if (date == null) return 'Required';

    final today = DateUtils.dateOnly(DateTime.now());

    if (date.isAfter(today)) {
      return 'Cannot be in the future';
    }

    return null;
  }

  String? _validateExpiry(String? value) {
    final date = _parseDate(value ?? '');

    if (date == null) return 'Required';

    final issue = _parseDate(_issue.text);

    if (issue != null && date.isBefore(issue)) {
      return 'Must be on or after issue date';
    }

    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final error = await context.read<InsuranceProvider>().save(
      Insurance(
        id: widget.item.id,
        insuredName: _name.text.trim(),
        relation: _relation.text.trim(),
        type: _type.text.trim(),
        provider: _provider.text.trim(),
        policyNo: _policy.text.trim(),
        amount: num.parse(_amount.text.trim()),
        issueDate: _parseDate(_issue.text),
        expiryDate: _parseDate(_expiry.text),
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
    bool allowFuture = false,
    TextInputType? keyboard,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDialogLabel(label),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          validator: validator ?? _required,
          keyboardType: keyboard,
          readOnly: isDate,
          onTap: isDate
              ? () => _pickDate(controller, allowFuture: allowFuture)
              : null,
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
    final saving = context.watch<InsuranceProvider>().isSaving;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _fieldPair(
                _field('Insured Name', _name, validator: _required),
                _field('Relation', _relation, validator: _required),
                constraints.maxWidth,
              ),

              const SizedBox(height: 16),

              _fieldPair(
                _field('Insurance Type', _type, validator: _required),
                _field('Insurance Provider', _provider, validator: _required),
                constraints.maxWidth,
              ),

              const SizedBox(height: 16),

              _fieldPair(
                _field('Policy Number', _policy, validator: _required),
                _field(
                  'Insured Amount',
                  _amount,
                  validator: _validateAmount,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                constraints.maxWidth,
              ),

              const SizedBox(height: 16),

              _fieldPair(
                _field(
                  'Issue Date',
                  _issue,
                  isDate: true,
                  validator: _validateIssue,
                ),
                _field(
                  'Expiry Date',
                  _expiry,
                  isDate: true,
                  allowFuture: true,
                  validator: _validateExpiry,
                ),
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

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../providers/company_profile_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class CompanyProfileView extends StatefulWidget {
  const CompanyProfileView({super.key});

  @override
  State<CompanyProfileView> createState() => _CompanyProfileViewState();
}

class _CompanyProfileViewState extends State<CompanyProfileView> {
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CompanyProfileProvider>().load();
    });
  }

  Future<void> _save() async {
    final provider = context.read<CompanyProfileProvider>();
    if (provider.isSaving || !_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final error = await provider.save();
    if (!mounted) return;
    Fluttertoast.showToast(
      msg:
          error ??
          'Display name saved. Company settings update API is still needed.',
      backgroundColor: error == null ? AppColors.appColor : AppColors.danger,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CompanyProfileProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Company',
        showAction: false,
        onTap: () {},
      ),
      body: Stack(
        children: [
          if (provider.error != null && provider.settings == null)
            _error(provider)
          else
            Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  _section(
                    'Sign-in',
                    CheckboxListTile(
                      value: provider.require2fa,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.appColor,
                      title: const Text(
                        'Admins and payroll users must use an authenticator app',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsMedium,
                          fontSize: 13,
                          color: Color(0xFF1F2A30),
                        ),
                      ),
                      onChanged: provider.isSaving
                          ? null
                          : (v) => provider.setRequire2fa(v ?? false),
                    ),
                  ),
                  _section('Company', _company(provider)),
                  _section('Statutory', _statutory(provider)),
                  _section(
                    'Professional tax registration numbers (per state)',
                    _ptSection(provider),
                  ),
                  _section('Payroll & attendance', _payroll(provider)),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(4, 0, 4, 16),
                    child: Text(
                      'Office GPS and geofence are set per branch in the Branches tab. Late marks, half days and overtime come from each shift and attendance policy.',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: provider.isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.appColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: provider.isSaving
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
                ],
              ),
            ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _error(CompanyProfileProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(15, 40, 15, 30),
      children: [
        Text(
          provider.error!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsMedium,
            fontSize: 13,
            color: AppColors.danger,
          ),
        ),
        TextButton(
          onPressed: provider.load,
          child: const Text(
            'Retry',
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              color: AppColors.appColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _section(String title, Widget child) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsBold,
              fontSize: 15,
              color: Color(0xFF1F2A30),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _company(CompanyProfileProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(
          'Display name',
          provider.displayNameController,
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Display name is required' : null,
        ),
        _field('Legal name', provider.legalNameController),
        const SizedBox(height: 4),
        Row(
          children: [
            _logo(provider),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: provider.isSaving ? null : provider.pickLogo,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.appColor,
                side: const BorderSide(color: AppColors.appColor),
                minimumSize: const Size(120, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Upload logo',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _logo(CompanyProfileProvider provider) {
    final local = provider.localLogoPath;
    final url = provider.logoUrl;

    Widget child;
    if (local != null) {
      child = Image.file(File(local), fit: BoxFit.cover);
    } else if (url != null) {
      child = Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _NoLogo(),
      );
    } else {
      child = const _NoLogo();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 64,
        height: 64,
        color: const Color(0xFFF5F8F7),
        child: child,
      ),
    );
  }

  Widget _statutory(CompanyProfileProvider provider) {
    return Column(
      children: [
        _field('PAN', provider.panController, caps: true),
        _field('TAN', provider.tanController, caps: true),
        _field('GSTIN', provider.gstinController, caps: true),
        _field('PF establishment code', provider.pfController),
        _field('ESIC employer code', provider.esicController),
      ],
    );
  }

  Widget _ptSection(CompanyProfileProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < provider.ptRows.length; i++) _ptRow(provider, i),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: provider.isSaving ? null : provider.addPtRow,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.appColor,
              side: const BorderSide(color: AppColors.appColor),
              minimumSize: const Size(110, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Add state',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _ptRow(CompanyProfileProvider provider, int index) {
    final row = provider.ptRows[index];
    final used = {
      for (var i = 0; i < provider.ptRows.length; i++)
        if (i != index && provider.ptRows[i].stateCode != null)
          provider.ptRows[i].stateCode!,
    };
    final options = [
      for (final state in provider.states)
        if (!used.contains(state.code) || state.code == row.stateCode) state,
    ];
    final selected = options.any((s) => s.code == row.stateCode)
        ? row.stateCode
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          _dropdown<String>(
            label: 'State',
            value: selected,
            hint: 'State...',
            items: [
              for (final state in options)
                DropdownMenuItem(
                  value: state.code,
                  child: Text(state.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (code) => provider.setPtState(index, code),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: row.numberController,
                  enabled: !provider.isSaving,
                  style: _fieldStyle,
                  decoration: _decoration(hint: 'Registration number'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: provider.isSaving
                    ? null
                    : () => provider.removePtRow(index),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                  minimumSize: const Size(88, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Remove',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _payroll(CompanyProfileProvider provider) {
    return Column(
      children: [
        _monthDropdown(
          'Financial year starts (payroll)',
          provider.financialYearStartMonth,
          provider.setFinancialYearStartMonth,
        ),
        _monthDropdown(
          'Leave year starts',
          provider.leaveYearStartMonth,
          provider.setLeaveYearStartMonth,
        ),
        _field(
          'Payroll cycle day (1–28)',
          provider.payrollCycleController,
          number: true,
          validator: (v) {
            final day = int.tryParse((v ?? '').trim());
            if (day == null || day < 1 || day > 28) return 'Enter 1 to 28';
            return null;
          },
        ),
        _dropdown<String>(
          label: 'Working days rule',
          value: provider.workingDaysRule,
          items: _ruleItems(
            CompanyProfileProvider.workingDaysRules,
            provider.workingDaysRule,
          ),
          onChanged: (v) {
            if (v != null) provider.setWorkingDaysRule(v);
          },
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Payroll day basis (proration)',
          value: provider.payrollDayBasis,
          items: _ruleItems(
            CompanyProfileProvider.payrollDayBases,
            provider.payrollDayBasis,
          ),
          onChanged: (v) {
            if (v != null) provider.setPayrollDayBasis(v);
          },
        ),
        const SizedBox(height: 12),
        _field('Time zone', provider.timezoneController),
        _field(
          'Optional holidays each employee may pick per year',
          provider.optionalHolidaysController,
          number: true,
          validator: (v) {
            final value = int.tryParse((v ?? '').trim());
            if (value == null || value < 0) return 'Enter 0 or more';
            return null;
          },
        ),
        _monthDropdown(
          'Tax regime cut-off month',
          provider.taxRegimeCutoffMonth,
          provider.setTaxRegimeCutoffMonth,
        ),
        _field(
          'Tax regime cut-off day',
          provider.taxCutoffDayController,
          number: true,
          validator: _dayValidator,
        ),
        _monthDropdown(
          'Proof window start month',
          provider.taxProofWindowStartMonth,
          provider.setProofStartMonth,
        ),
        _field(
          'Proof window start day',
          provider.proofStartDayController,
          number: true,
          validator: _dayValidator,
        ),
        _monthDropdown(
          'Proof window end month',
          provider.taxProofWindowEndMonth,
          provider.setProofEndMonth,
        ),
        _field(
          'Proof window end day',
          provider.proofEndDayController,
          number: true,
          validator: _dayValidator,
        ),
      ],
    );
  }

  String? _dayValidator(String? value) {
    final day = int.tryParse((value ?? '').trim());
    if (day == null || day < 1 || day > 31) return 'Enter 1 to 31';
    return null;
  }

  List<DropdownMenuItem<String>> _ruleItems(
    Map<String, String> labels,
    String current,
  ) {
    final values = [
      ...labels.keys,
      if (current.isNotEmpty && !labels.containsKey(current)) current,
    ];
    return [
      for (final value in values)
        DropdownMenuItem(
          value: value,
          child: Text(labels[value] ?? value, overflow: TextOverflow.ellipsis),
        ),
    ];
  }

  Widget _monthDropdown(String label, int value, void Function(int) onChanged) {
    final month = value.clamp(1, 12);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _dropdown<int>(
        label: label,
        value: month,
        items: [
          for (var i = 1; i <= 12; i++)
            DropdownMenuItem(
              value: i,
              child: Text(CompanyProfileProvider.months[i - 1]),
            ),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool caps = false,
    bool number = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _labelStyle),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            style: _fieldStyle,
            textCapitalization: caps
                ? TextCapitalization.characters
                : TextCapitalization.words,
            keyboardType: number ? TextInputType.number : TextInputType.text,
            inputFormatters: number
                ? [FilteringTextInputFormatter.digitsOnly]
                : null,
            validator: validator,
            decoration: _decoration(),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _labelStyle),
        const SizedBox(height: 6),
        InputDecorator(
          decoration: _decoration().copyWith(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 2,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              hint: hint == null
                  ? null
                  : Text(
                      hint,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 14,
                        color: AppColors.textGrey,
                      ),
                    ),
              dropdownColor: Colors.white,
              style: _fieldStyle,
              items: items,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _NoLogo extends StatelessWidget {
  const _NoLogo();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No logo',
        style: TextStyle(
          fontFamily: FontFamily.poppinsMedium,
          fontSize: 11,
          color: AppColors.textGrey,
        ),
      ),
    );
  }
}

const _labelStyle = TextStyle(
  fontFamily: FontFamily.poppinsSemiBold,
  fontSize: 12,
  color: Color(0xFF1F2A30),
);

const _fieldStyle = TextStyle(
  fontFamily: FontFamily.poppinsMedium,
  fontSize: 14,
  color: Color(0xFF1F2A30),
);

InputDecoration _decoration({String? hint}) => InputDecoration(
  hintText: hint,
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
  filled: true,
  fillColor: const Color(0xFFF5F8F7),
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

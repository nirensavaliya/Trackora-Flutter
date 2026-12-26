import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/utills/file_download.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/salary_finance_model.dart';
import 'package:trackora/screens/salary/providers/salary_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class SalaryScreen extends StatefulWidget {
  const SalaryScreen({super.key});

  @override
  State<SalaryScreen> createState() => _SalaryScreenState();
}

class _SalaryScreenState extends State<SalaryScreen> {
  final _bankName = TextEditingController();
  final _branch = TextEditingController();
  final _accountNo = TextEditingController();
  final _ifsc = TextEditingController();
  final _accountType = TextEditingController();
  final _nameAsPerBank = TextEditingController();
  final _paymentType = TextEditingController();
  String _syncedPaymentKey = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SalaryProvider>().load();
    });
  }

  @override
  void dispose() {
    _bankName.dispose();
    _branch.dispose();
    _accountNo.dispose();
    _ifsc.dispose();
    _accountType.dispose();
    _nameAsPerBank.dispose();
    _paymentType.dispose();
    super.dispose();
  }

  void _syncBankFields(PaymentDetails? payment) {
    if (payment == null) return;
    final key = [
      payment.bankName,
      payment.branch,
      payment.accountNo,
      payment.ifsc,
      payment.accountType,
      payment.nameAsPerBank,
      payment.paymentType,
      payment.effectiveFrom,
    ].join('|');
    if (key == _syncedPaymentKey) return;
    _syncedPaymentKey = key;
    _bankName.text = paymentField(payment.bankName);
    _branch.text = paymentField(payment.branch);
    _accountNo.text = paymentField(payment.accountNo);
    _ifsc.text = paymentField(payment.ifsc);
    _accountType.text = paymentField(payment.accountType);
    _nameAsPerBank.text = paymentField(payment.nameAsPerBank);
    _paymentType.text = paymentField(payment.paymentType).isEmpty
        ? 'bank'
        : paymentField(payment.paymentType);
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

  void _missingApi(String action) {
    _toast('$action API is not available yet', error: true);
  }

  Future<void> _saveBankDetails() async {
    final error = await context.read<SalaryProvider>().saveBankDetails(
      bankName: _bankName.text,
      branch: _branch.text,
      accountNo: _accountNo.text,
      ifsc: _ifsc.text,
      accountType: _accountType.text,
      nameAsPerBank: _nameAsPerBank.text,
      paymentType: _paymentType.text,
    );
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Payment details updated');
  }

  Future<void> _saveTaxDraft() async {
    final error = await context.read<SalaryProvider>().saveTaxDraft();
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Tax draft saved');
  }

  Future<void> _submitTax() async {
    final error = await context.read<SalaryProvider>().submitTaxDeclaration();
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Tax declaration submitted');
  }

  Future<void> _uploadProof() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null || !mounted) return;

    final error = await context.read<SalaryProvider>().uploadTaxProof(
      path: image.path,
      fileName: image.name,
    );
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Proof uploaded');
  }

  Future<void> _downloadSlip(SalarySlipItem slip) async {
    final result = await context.read<SalaryProvider>().downloadOfficialSlip(
      slip.monthYear,
    );
    if (!mounted) return;
    if (result.error != null || result.bytes == null) {
      _toast(result.error ?? 'Unable to download salary slip', error: true);
      return;
    }

    try {
      await saveDownloadedFile(
        fileName: 'salary-slip-${slip.monthYear}.pdf',
        bytes: result.bytes!,
      );
      if (!mounted) return;
      _toast('Salary slip downloaded');
    } catch (e) {
      if (!mounted) return;
      _toast('Unable to save salary slip', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SalaryProvider>();
    _syncBankFields(provider.payment);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Salary',
        showAction: false,
        onTap: null,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.appColor,
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                if (provider.errorMessage != null &&
                    provider.payment == null &&
                    provider.statutory == null &&
                    provider.salarySetup == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      provider.errorMessage!,
                      style: _text(13, color: AppColors.danger),
                    ),
                  ),
                _bankCard(provider),
                const SizedBox(height: 12),
                _statutoryCard(provider.statutory),
                const SizedBox(height: 12),
                _salaryCard(provider.salarySetup),
                const SizedBox(height: 12),
                _slipsCard(provider),
                const SizedBox(height: 12),
                _taxCard(provider),
                const SizedBox(height: 12),
                _form16Card(),
              ],
            ),
          ),
          if (provider.isLoading || provider.downloadingMonth != null)
            const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _text(16, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: _text(13, color: AppColors.muted)),
          ),
          Text(value, style: _text(13, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _inputField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(12, color: AppColors.title)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            style: _text(13, weight: FontWeight.w700),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppColors.scaffoldBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.appColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bankCard(SalaryProvider provider) {
    final payment = provider.payment;
    return _card(
      title: 'Bank / Payment Details',
      child: payment == null
          ? Text(
              'Payment details unavailable',
              style: _text(13, color: AppColors.muted),
            )
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _inputField('Bank name', _bankName)),
                    const SizedBox(width: 8),
                    Expanded(child: _inputField('Branch', _branch)),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _inputField('Account no', _accountNo)),
                    const SizedBox(width: 8),
                    Expanded(child: _inputField('IFSC', _ifsc)),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _inputField('Account type', _accountType)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _inputField('Name as per bank', _nameAsPerBank),
                    ),
                  ],
                ),
                _inputField('Payment type', _paymentType),
                const SizedBox(height: 4),
                _primaryButton(
                  label: provider.isSavingBank
                      ? 'Saving...'
                      : 'Save bank details',
                  onPressed: provider.isSavingBank
                      ? null
                      : () => _saveBankDetails(),
                ),
              ],
            ),
    );
  }

  Widget _statutoryCard(StatutoryDetails? statutory) {
    return _card(
      title: 'Statutory Details',
      child: statutory == null
          ? Text(
              'Statutory details unavailable',
              style: _text(13, color: AppColors.muted),
            )
          : Column(
              children: [
                _row('PF applicable', financeYesNo(statutory.pfApplicable)),
                const Divider(height: 1, color: AppColors.border),
                _row('PF account no', statutory.pfAccountNo),
                const Divider(height: 1, color: AppColors.border),
                _row('UAN no', statutory.uanNo),
                const Divider(height: 1, color: AppColors.border),
                _row('ESIC applicable', financeYesNo(statutory.esicApplicable)),
                const Divider(height: 1, color: AppColors.border),
                _row('ESIC no', statutory.esicNo),
                const Divider(height: 1, color: AppColors.border),
                _row('Professional tax', financeYesNo(statutory.ptApplicable)),
                const Divider(height: 1, color: AppColors.border),
                _row('TDS applicable', financeYesNo(statutory.tdsApplicable)),
                const Divider(height: 1, color: AppColors.border),
                _row('Tax regime', statutory.taxRegime),
              ],
            ),
    );
  }

  Widget _salaryCard(SalarySetupDetails? setup) {
    return _card(
      title: 'Salary Setup',
      child: setup == null
          ? Text(
              'Salary setup unavailable',
              style: _text(13, color: AppColors.muted),
            )
          : Column(
              children: [
                _highlight('Actual salary', setup.actualSalary),
                _row('Status', setup.status),
                const Divider(height: 1, color: AppColors.border),
                _row('Effective from', setup.effectiveFrom),
                const Divider(height: 1, color: AppColors.border),
                _row('Calculation', setup.calculation),
                const Divider(height: 1, color: AppColors.border),
                _row('Bank salary', setup.bankSalary),
                const Divider(height: 1, color: AppColors.border),
                _row('Structure', setup.structure),
                const Divider(height: 1, color: AppColors.border),
                _row('Gross salary', setup.grossSalary),
              ],
            ),
    );
  }

  Widget _highlight(String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: _text(
                13,
                weight: FontWeight.w700,
                color: AppColors.appColor,
              ),
            ),
          ),
          Text(
            value,
            style: _text(
              16,
              weight: FontWeight.w800,
              color: AppColors.appColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _slipsCard(SalaryProvider provider) {
    return _card(
      title: 'Salary Slips',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Year', style: _text(12, color: AppColors.muted)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: provider.slipYear,
                isExpanded: true,
                items: [
                  for (
                    var year = DateTime.now().year;
                    year >= DateTime.now().year - 4;
                    year--
                  )
                    DropdownMenuItem(value: year, child: Text('$year')),
                ],
                onChanged: provider.isSlipLoading
                    ? null
                    : (year) {
                        if (year != null) provider.changeSlipYear(year);
                      },
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (provider.isSlipLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (provider.slips.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'No salary slips for this year',
                style: _text(13, color: AppColors.muted),
              ),
            )
          else
            for (final slip in provider.slips)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.appColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        slip.monthYear,
                        style: _text(14, weight: FontWeight.w800),
                      ),
                    ),
                    _outlineButton(
                      label: 'PDF download',
                      loading: provider.downloadingMonth == slip.monthYear,
                      onPressed: provider.downloadingMonth == null
                          ? () => _downloadSlip(slip)
                          : null,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _taxCard(SalaryProvider provider) {
    final tax = provider.tax;
    final regime = provider.taxRegime;
    return _card(
      title: 'Tax declaration',
      child: tax == null
          ? Text(
              'Tax declaration unavailable',
              style: _text(13, color: AppColors.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FY ${tax.financialYear} · ${tax.status} · regime $regime · Cut-off ${tax.cutoff}; proofs ${tax.proofFrom} to ${tax.proofTo}.',
                  style: _text(12, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Text('Regime', style: _text(12, color: AppColors.muted)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: regime == 'OLD' ? 'OLD' : 'NEW',
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'NEW', child: Text('New')),
                        DropdownMenuItem(value: 'OLD', child: Text('Old')),
                      ],
                      onChanged: (value) {
                        if (value != null) provider.setTaxRegime(value);
                      },
                    ),
                  ),
                ),
                if (regime == 'NEW') ...[
                  const SizedBox(height: 10),
                  Text(
                    'The new regime does not use chapter VI-A declarations. You can still pick the regime for this FY.',
                    style: _text(12, color: AppColors.muted),
                  ),
                ],
                if (tax.regimeLocked) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Regime is locked for this financial year.',
                    style: _text(12, color: AppColors.muted),
                  ),
                ],
                if (tax.proofNames.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final name in tax.proofNames)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        name,
                        style: _text(12, color: AppColors.muted),
                      ),
                    ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _outlineButton(
                      label: provider.isSavingTax ? 'Saving...' : 'Save draft',
                      loading: provider.isSavingTax,
                      onPressed:
                          provider.isSavingTax ||
                              provider.isSubmittingTax ||
                              provider.isUploadingProof
                          ? null
                          : _saveTaxDraft,
                    ),
                    _primaryButton(
                      label: provider.isSubmittingTax
                          ? 'Submitting...'
                          : 'Submit',
                      compact: true,
                      onPressed:
                          provider.isSavingTax ||
                              provider.isSubmittingTax ||
                              provider.isUploadingProof
                          ? null
                          : _submitTax,
                    ),
                    _outlineButton(
                      label: provider.isUploadingProof
                          ? 'Uploading...'
                          : 'Upload proof',
                      loading: provider.isUploadingProof,
                      onPressed:
                          provider.isSavingTax ||
                              provider.isSubmittingTax ||
                              provider.isUploadingProof
                          ? null
                          : _uploadProof,
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _form16Card() {
    return _card(
      title: 'Form 16',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Part B is built from locked payroll runs this FY. Part A is the TRACES PDF your employer uploads.',
            style: _text(12, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          _primaryButton(
            label: 'Download Form 16',
            onPressed: () => _missingApi('Download Form 16'),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool compact = false,
  }) {
    return SizedBox(
      width: compact ? null : double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.appColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 14,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: _text(13, weight: FontWeight.w800, color: Colors.white),
        ),
      ),
    );
  }

  Widget _outlineButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return OutlinedButton(
      onPressed: loading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.appColor,
        side: const BorderSide(color: AppColors.appColor),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              label,
              style: _text(
                12,
                weight: FontWeight.w800,
                color: AppColors.appColor,
              ),
            ),
    );
  }
}

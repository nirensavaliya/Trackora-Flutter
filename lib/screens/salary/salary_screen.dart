import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/utills/file_download.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/loan_model.dart';
import 'package:trackora/data/models/previous_employment_model.dart';
import 'package:trackora/data/models/salary_finance_model.dart';
import 'package:trackora/data/models/salary_timeline_model.dart';
import 'package:trackora/screens/salary/providers/salary_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/screens/salary/view/declaration_view.dart';
import 'package:trackora/screens/salary/view/financial_year_dropdown.dart';

import '../../core/widgets/manage_tax_view.dart';
enum SalaryMode { payDetails, manageTax }

class SalaryScreen extends StatefulWidget {
  final SalaryMode mode;

  const SalaryScreen({super.key, this.mode = SalaryMode.payDetails});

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

  bool _editingBank = false;
  bool _showAccountNo = false;
  int _payView = 0; // 0 = Salary overview, 1 = Pay slips
  final Set<int> _hiddenRevisions = {};
  int _taxView = 0;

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
    setState(() => _editingBank = false);
    _toast('Payment details updated');
  }

  Future<void> _changeRegime(String regime) async {
    final error = await context.read<SalaryProvider>().changeDeclarationRegime(
      regime,
    );
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Tax regime updated');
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

  Future<void> _downloadForm16() async {
    final provider = context.read<SalaryProvider>();
    final year = provider.form16Year;
    final result = await provider.downloadForm16();
    if (!mounted) return;
    if (result.error != null || result.bytes == null) {
      _toast(result.error ?? 'Unable to download Form 16', error: true);
      return;
    }

    try {
      await saveDownloadedFile(
        fileName: 'form-16-$year.pdf',
        bytes: result.bytes!,
      );
      if (!mounted) return;
      _toast('Form 16 downloaded');
    } catch (e) {
      if (!mounted) return;
      _toast('Unable to save Form 16', error: true);
    }
  }

  // @override
  // Widget build(BuildContext context) {
  //   final provider = context.watch<SalaryProvider>();
  //   _syncBankFields(provider.payment);
  //
  //   return DefaultTabController(
  //     length: 4,
  //     child: Scaffold(
  //       backgroundColor: AppColors.scaffoldBg,
  //       appBar: const WorkforceAppBar(
  //         title: 'Salary',
  //         showAction: false,
  //         onTap: null,
  //       ),
  //       body: Stack(
  //         children: [
  //           Column(
  //             children: [
  //               Container(
  //                 color: Colors.white,
  //                 width: double.infinity,
  //                 child: TabBar(
  //                   isScrollable: true,
  //                   tabAlignment: TabAlignment.start,
  //                   labelColor: AppColors.appColor,
  //                   unselectedLabelColor: AppColors.muted,
  //                   indicatorColor: AppColors.appColor,
  //                   indicatorWeight: 3,
  //                   labelStyle: _text(13, weight: FontWeight.w800),
  //                   unselectedLabelStyle: _text(13),
  //                   tabs: const [
  //                     Tab(text: 'Bank & Statutory'),
  //                     Tab(text: 'Pay details'),
  //                     Tab(text: 'Manage tax'),
  //                     Tab(text: 'Loans'),
  //                   ],
  //                 ),
  //               ),
  //               if (provider.errorMessage != null)
  //                 Padding(
  //                   padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
  //                   child: Text(
  //                     provider.errorMessage!,
  //                     style: _text(13, color: AppColors.danger),
  //                   ),
  //                 ),
  //               Expanded(
  //                 child: TabBarView(
  //                   children: [
  //                     _tabList(provider, [
  //                       _bankCard(provider),
  //                       _statutoryCard(provider),
  //                     ]),
  //                     _tabList(provider, [
  //                       _payToggle(),
  //                       if (_payView == 0)
  //                         ..._overview(provider.revisions)
  //                       else
  //                         _slipsCard(provider),
  //                     ]),
  //                     _tabList(provider, [
  //                       _taxChips(),
  //                       if (_taxView == 0)
  //                         TaxComputationView(
  //                           data: provider.computation,
  //                           regime: provider.computationRegime,
  //                           loading: provider.isComputationLoading,
  //                           error: provider.computationError,
  //                           onRegimeChanged: provider.changeComputationRegime,
  //                         )
  //                       else if (_taxView == 1)
  //                         _previousEmployment(provider)
  //                       else if (_taxView == 2)
  //                           DeclarationsView(
  //                             provider: provider,
  //                             onRegimeChanged: _changeRegime,
  //                             footer: _taxCard(provider),
  //                           )
  //                         else
  //                           _form16Card(),
  //                     ]),
  //                     _tabList(provider, [
  //                       if (provider.loans.isEmpty)
  //                         _card(
  //                           title: 'Loans',
  //                           child: _empty(
  //                             provider.loanError ?? 'No loans found',
  //                           ),
  //                         )
  //                       else
  //                         for (final loan in provider.loans) _loanCard(loan),
  //                     ]),
  //                   ],
  //                 ),
  //               ),
  //             ],
  //           ),
  //           if (provider.isLoading ||
  //               provider.downloadingMonth != null ||
  //               provider.isPrevLoading ||
  //               provider.isDeclarationLoading ||
  //               provider.isReviewLoading)
  //             const AppLoaderOverlay(),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SalaryProvider>();
    _syncBankFields(provider.payment);

    final isPay = widget.mode == SalaryMode.payDetails;

    return DefaultTabController(
      length: isPay ? 2 : 1,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: WorkforceAppBar(
          title: isPay ? 'Salary' : 'Tax & Declaration',
          showAction: false,
          onTap: null,
        ),
        body: Stack(
          children: [
            Column(
              children: [
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: AppColors.appColor,
                    unselectedLabelColor: AppColors.muted,
                    indicatorColor: AppColors.appColor,
                    indicatorWeight: 3,
                    labelStyle: _text(13, weight: FontWeight.w800),
                    unselectedLabelStyle: _text(13),
                    tabs: isPay
                        ? const [
                      Tab(text: 'Bank & Statutory'),
                      Tab(text: 'Pay details'),
                    ]
                        : const [Tab(text: 'Manage tax')],
                  ),
                ),
                if (provider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text(
                      provider.errorMessage!,
                      style: _text(13, color: AppColors.danger),
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    children: isPay
                        ? [
                      _tabList(provider, [
                        _bankCard(provider),
                        _statutoryCard(provider),
                      ]),
                      _tabList(provider, _payChildren(provider)),
                    ]
                        : [_tabList(provider, _taxChildren(provider))],
                  ),
                ),
              ],
            ),
            if (provider.isLoading ||
                provider.downloadingMonth != null ||
                provider.isPrevLoading ||
                provider.isDeclarationLoading ||
                provider.isReviewLoading)
              const AppLoaderOverlay(),
          ],
        ),
      ),
    );
  }

  List<Widget> _payChildren(SalaryProvider provider) => [
    _payToggle(),
    if (_payView == 0)
      ..._overview(provider.revisions)
    else if (_payView == 1)
      _slipsCard(provider)
    else
      SalaryTemplatesView(provider: provider),
  ];



  List<Widget> _taxChildren(SalaryProvider provider) => [
    _taxChips(),
    if (_taxView == 0)
      TaxComputationView(
        data: provider.computation,
        regime: provider.computationRegime,
        loading: provider.isComputationLoading,
        error: provider.computationError,
        onRegimeChanged: provider.changeComputationRegime,
      )
    else if (_taxView == 1)
      _previousEmployment(provider)
    else if (_taxView == 2)
        DeclarationsView(
          provider: provider,
          onRegimeChanged: _changeRegime,
          footer: _taxCard(provider),
        )
      else
        _form16Card(provider),
  ];

  Widget _tabList(SalaryProvider provider, List<Widget> children) {
    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: provider.load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: children.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }

  // ---------------- helpers ----------------

  String _dash(String v) => v.trim().isEmpty ? '—' : v.trim();

  String _cap(String v) => v.trim().isEmpty
      ? '—'
      : '${v.trim()[0].toUpperCase()}${v.trim().substring(1).toLowerCase()}';

  String _yn(bool v) => v ? 'Yes' : 'No';

  String _date(String v) {
    final d = DateTime.tryParse(v);
    if (d == null) return _dash(v);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}-${two(d.month)}-${d.year}';
  }

  String _monthYear(String v) {
    final d = DateTime.tryParse(v);
    if (d == null) return _dash(v);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  String _money(num value) {
    final parts = value.toStringAsFixed(value % 1 == 0 ? 0 : 2).split('.');
    var digits = parts.first;
    if (digits.length > 3) {
      final last = digits.substring(digits.length - 3);
      final rest = digits
          .substring(0, digits.length - 3)
          .replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (_) => ',');
      digits = '$rest,$last';
    }
    return parts.length > 1 ? '$digits.${parts[1]}' : digits;
  }

  Widget _empty(String message) =>
      Text(message, style: _text(13, color: AppColors.muted));

  Widget _card({required String title, required Widget child, Widget? action}) {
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
          Row(
            children: [
              Expanded(
                child: Text(title, style: _text(16, weight: FontWeight.w800)),
              ),
              if (action != null) action,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _detail(String label, String value, {Widget? trailing}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(label, style: _text(13, color: AppColors.muted)),
          ),
          Expanded(
            flex: 6,
            child: Row(
              children: [
                Flexible(
                  child: Text(value, style: _text(13, weight: FontWeight.w700)),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 2),
    child: Text(
      title,
      style: _text(13, weight: FontWeight.w800, color: AppColors.appColor),
    ),
  );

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

  // ---------------- Bank & Statutory ----------------

  Widget _bankCard(SalaryProvider provider) {
    final payment = provider.payment;
    if (payment == null) {
      return _card(
        title: 'Bank details',
        child: _empty('Payment details unavailable'),
      );
    }
    return _card(
      title: 'Bank details',
      // For Edit
      // action: _outlineButton(
      //   label: _editingBank ? 'Cancel' : 'Edit',
      //   onPressed: provider.isSavingBank
      //       ? null
      //       : () => setState(() {
      //     _editingBank = !_editingBank;
      //     _syncedPaymentKey = '';
      //   }),
      // ),
      child: _editingBank ? _bankForm(provider) : _bankView(payment),
    );
  }

  Widget _bankView(PaymentDetails payment) {
    final account = paymentField(payment.accountNo);
    final masked = account.length <= 4
        ? account
        : 'XXXXXX${account.substring(account.length - 4)}';

    return Column(
      children: [
        _detail('Effective from', _date(paymentField(payment.effectiveFrom))),
        _detail('Payment type', _cap(paymentField(payment.paymentType))),
        _detail('Bank name', _dash(paymentField(payment.bankName))),
        _detail('Bank branch', _dash(paymentField(payment.branch))),
        _detail(
          'Account no',
          _dash(_showAccountNo ? account : masked),
          trailing: account.length <= 4
              ? null
              : InkWell(
            onTap: () =>
                setState(() => _showAccountNo = !_showAccountNo),
            child: Icon(
              _showAccountNo
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
              color: AppColors.muted,
            ),
          ),
        ),
        _detail('Account type', _cap(paymentField(payment.accountType))),
        _detail('Name as per bank', _dash(paymentField(payment.nameAsPerBank))),
        _detail('IFSC code', _dash(paymentField(payment.ifsc))),
      ],
    );
  }

  Widget _bankForm(SalaryProvider provider) {
    return Column(
      children: [
        _inputField('Bank name', _bankName),
        _inputField('Branch', _branch),
        _inputField('Account no', _accountNo),
        _inputField('IFSC', _ifsc),
        _inputField('Account type', _accountType),
        _inputField('Name as per bank', _nameAsPerBank),
        _inputField('Payment type', _paymentType),
        const SizedBox(height: 4),
        _primaryButton(
          label: provider.isSavingBank ? 'Saving...' : 'Save bank details',
          onPressed: provider.isSavingBank ? null : _saveBankDetails,
        ),
      ],
    );
  }

  Widget _statutoryCard(SalaryProvider provider) {
    final s = provider.statutory;
    final list = provider.revisions;
    final r = list.isEmpty
        ? null
        : list.firstWhere((e) => e.isCurrent, orElse: () => list.first);

    if (s == null && r == null) {
      return _card(
        title: 'Statutory details',
        child: _empty('Statutory details unavailable'),
      );
    }

    return _card(
      title: 'Statutory details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('PF details'),
          _detail(
            'PF',
            s != null ? financeYesNo(s.pfApplicable) : _yn(r!.pfApplicable),
          ),
          _detail('PF group', _dash(r?.pfGroup ?? '')),
          _detail('PF join date', _date(r?.pfJoinDate ?? '')),
          _detail('UAN no', _dash(s?.uanNo ?? '')),
          _detail('PF account no', _dash(s?.pfAccountNo ?? '')),
          _section('ESIC details'),
          _detail(
            'ESIC',
            s != null ? financeYesNo(s.esicApplicable) : _yn(r!.esicApplicable),
          ),
          _detail('ESIC group', _dash(r?.esicGroup ?? '')),
          _detail('ESIC join date', _date(r?.esicJoinDate ?? '')),
          _detail('ESIC no', _dash(s?.esicNo ?? '')),
          _section('TDS details'),
          _detail(
            'TDS',
            s != null ? financeYesNo(s.tdsApplicable) : _yn(r!.tdsApplicable),
          ),
          _detail('Tax regime', _cap(s?.taxRegime ?? '')),
          _detail('Deduction cycle', _cap(r?.tdsCycle ?? '')),
          _section('PT and LWF'),
          _detail(
            'PT',
            s != null ? financeYesNo(s.ptApplicable) : _yn(r!.ptApplicable),
          ),
          _detail('LWF', r == null ? '—' : _yn(r.lwfApplicable)),
        ],
      ),
    );
  }

  // ---------------- Manage tax ----------------

  Widget _taxChips() {
    const labels = [
      'IT computation',
      'Previous employment',
      'Declarations',
      'Form 16',
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(labels[i]),
                selected: _taxView == i,
                showCheckmark: false,
                selectedColor: AppColors.appColor,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: _taxView == i ? AppColors.appColor : AppColors.border,
                ),
                shape: const StadiumBorder(),
                labelStyle: _text(
                  12,
                  weight: FontWeight.w700,
                  color: _taxView == i ? Colors.white : AppColors.title,
                ),
                onSelected: (_) {
                  setState(() => _taxView = i);
                  final provider = context.read<SalaryProvider>();
                  if (i == 1 && !provider.prevLoaded && !provider.isPrevLoading) {
                    provider.loadPreviousEmployment();
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  String _rowMonth(String value) {
    final d = DateTime.tryParse(value.length == 7 ? '$value-01' : value);
    return d == null ? _dash(value) : _monthYear(d.toIso8601String());
  }

  Widget _employeeDropdown(SalaryProvider provider) {
    final employees = provider.openingBalances
        .where((e) => e.employeeId.isNotEmpty)
        .toList();
    final selectedLabels = [
      'My details',
      for (final e in employees) e.label,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: provider.prevEmployeeId,
          isExpanded: true,
          itemHeight: null,
          menuMaxHeight: 360,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          style: _text(13),
          selectedItemBuilder: (_) => [
            for (final label in selectedLabels)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(13),
                ),
              ),
          ],
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('My details'),
            ),
            for (final e in employees)
              DropdownMenuItem<String?>(
                value: e.employeeId,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name, style: _text(13, weight: FontWeight.w600)),
                      if (e.employeeCode.isNotEmpty)
                        Text(
                          e.employeeCode,
                          style: _text(11, color: AppColors.muted),
                        ),
                    ],
                  ),
                ),
              ),
          ],
          onChanged: employees.isEmpty || provider.isPrevLoading
              ? null
              : provider.selectPrevEmployee,
        ),
      ),
    );
  }

  Widget _previousEmployment(SalaryProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: FinancialYearDropdown(
                value: provider.prevYear,
                onChanged: provider.isPrevLoading
                    ? null
                    : (fy) => provider.loadPreviousEmployment(year: fy),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _employeeDropdown(provider)),
          ],
        ),
        const SizedBox(height: 12),
        if (provider.prevError != null && !provider.isPrevLoading)
          _card(
            title: 'Previous employment',
            child: _empty(provider.prevError!),
          )
        else
          _previousRowsTable(provider.previousEmployment),
      ],
    );
  }

  Widget _previousRowsTable(PreviousEmploymentData? data) {
    const widths = [90.0, 100.0, 110.0, 120.0, 100.0];
    const headers = [
      'Month',
      'Gross',
      'Employee PF',
      'Professional tax',
      'Income tax',
    ];
    final rows = data?.rows ?? const <PreviousEmploymentRow>[];

    Widget cell(String value, int i, {bool head = false}) => SizedBox(
      width: widths[i],
      child: Text(
        value,
        style: head
            ? _text(12, weight: FontWeight.w700, color: AppColors.muted)
            : _text(13),
      ),
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  color: const Color(0xFFF3F6F6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < headers.length; i++)
                        cell(headers[i], i, head: true),
                    ],
                  ),
                ),
                for (final r in rows)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Row(
                      children: [
                        cell(_rowMonth(r.month), 0),
                        cell('₹${_money(r.gross)}', 1),
                        cell('₹${_money(r.employeePf)}', 2),
                        cell('₹${_money(r.professionalTax)}', 3),
                        cell('₹${_money(r.incomeTax)}', 4),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(child: _empty('No previous employment data')),
            ),
        ],
      ),
    );
  }

  // ---------------- Loans ----------------

  Widget _loanCard(LoanItem loan) {
    String amount(num? v) => v == null ? '—' : '₹${_money(v)}';
    return _card(
      title: loan.title.isEmpty ? 'Loan' : loan.title,
      action: loan.status.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.appColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                loan.status,
                style: _text(
                  10,
                  weight: FontWeight.w800,
                  color: AppColors.appColor,
                ),
              ),
            ),
      child: Column(
        children: [
          _detail('Amount', amount(loan.amount)),
          _detail('EMI', amount(loan.emi)),
          _detail('Outstanding', amount(loan.outstanding)),
          if (loan.tenure != null) _detail('Tenure', '${loan.tenure} months'),
          if (loan.startDate.isNotEmpty)
            _detail('Start', _monthYear(loan.startDate)),
          if (loan.reason.isNotEmpty) _detail('Reason', loan.reason),
        ],
      ),
    );
  }

  // ---------------- Pay details ----------------

  Widget _payToggle() {
    Widget chip(String label, int index) {
      final selected = _payView == index;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.appColor,
        backgroundColor: Colors.white,
        side: BorderSide(
          color: selected ? AppColors.appColor : AppColors.border,
        ),
        shape: const StadiumBorder(),
        labelStyle: _text(
          12,
          weight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.title,
        ),
        onSelected: (_) => setState(() => _payView = index),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip('Salary overview', 0),
        chip('Pay slips', 1),
        if (context.read<SalaryProvider>().isManager)
          chip('Salary structure', 2),
      ],
    );
  }

  List<Widget> _overview(List<SalaryRevision> list) {
    if (list.isEmpty) {
      return [
        _card(title: 'Salary', child: _empty('Salary setup unavailable')),
      ];
    }
    return [
      Text(
        'Salary timeline · ${list.length} '
            '${list.length == 1 ? 'revision' : 'revisions'}',
        style: _text(15, weight: FontWeight.w800),
      ),
      for (var i = 0; i < list.length; i++) _revisionCard(list[i], i),
    ];
  }

  Widget _revisionCard(SalaryRevision r, int index) {
    final hidden = _hiddenRevisions.contains(index);

    return _card(
      title: r.isCurrent ? 'Salary · Current' : 'Salary',
      action: _outlineButton(
        label: hidden ? 'View details' : 'Hide details',
        onPressed: () => setState(() {
          hidden
              ? _hiddenRevisions.remove(index)
              : _hiddenRevisions.add(index);
        }),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Effective from ${_monthYear(r.effectiveFrom)}',
            style: _text(12, color: AppColors.muted),
          ),
          if (!hidden) ...[
            _section('Salary details'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _tile('Salary', _money(r.actualSalary))),
                const SizedBox(width: 8),
                Expanded(child: _tile('Bank salary', _money(r.bankSalary))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _tile('Calculation type', _cap(r.calculationType)),
                ),
                const SizedBox(width: 8),
                Expanded(child: _tile('Pay schedule', _dash(r.paySchedule))),
              ],
            ),
            _section('Statutory details'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _flag('PT', r.ptApplicable),
                _flag('ESIC', r.esicApplicable),
                _flag('TDS', r.tdsApplicable),
                _flag('PF', r.pfApplicable),
                _flag('LWF', r.lwfApplicable),
              ],
            ),
            _section('Salary breakup'),
            _detail('Structure name', _dash(r.structureName)),
            _detail('Structure by', _cap(r.structureInterval)),
            const SizedBox(height: 10),
            _breakup(r),
            _section('Approval details'),
            _detail('Status', _cap(r.requestStatus)),
            _detail(
              'Next approvers',
              r.nextApprovers.isEmpty
                  ? 'No approver pending'
                  : r.nextApprovers.join(', '),
            ),
            _detail('Last action by', _dash(r.lastAction)),
          ],
        ],
      ),
    );
  }

  Widget _tile(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(11, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(value, style: _text(14, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _flag(String label, bool on) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          on ? Icons.check_circle : Icons.cancel,
          size: 18,
          color: on ? AppColors.appColor : AppColors.danger,
        ),
        const SizedBox(width: 6),
        Text(label, style: _text(13)),
      ],
    );
  }

  Widget _breakup(SalaryRevision r) {
    final yearly = const {
      'yearly',
      'annual',
      'annually',
    }.contains(r.structureInterval.toLowerCase());

    TableRow line(String a, String b, String c, {bool header = false}) {
      Widget cell(String t, TextAlign align) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Text(
          t,
          textAlign: align,
          style: _text(
            12,
            weight: header ? FontWeight.w800 : FontWeight.w600,
            color: header ? AppColors.muted : AppColors.title,
          ),
        ),
      );
      return TableRow(
        children: [
          cell(a, TextAlign.left),
          cell(b, TextAlign.right),
          cell(c, TextAlign.right),
        ],
      );
    }

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.3),
        1: FlexColumnWidth(),
        2: FlexColumnWidth(1.1),
      },
      border: TableBorder.all(color: AppColors.border),
      children: [
        line('Earnings', 'Monthly', 'Annually', header: true),
        for (final c in r.components)
          line(
            c.name,
            _money(yearly ? c.value / 12 : c.value),
            _money(yearly ? c.value : c.value * 12),
          ),
      ],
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
      title: 'Submit & proofs',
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

  Widget _form16Card(SalaryProvider provider) {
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
          FinancialYearDropdown(
            value: provider.form16Year,
            onChanged: provider.isDownloadingForm16
                ? null
                : provider.changeForm16Year,
          ),
          const SizedBox(height: 12),
          _primaryButton(
            label: provider.isDownloadingForm16
                ? 'Downloading...'
                : 'Download Form 16',
            onPressed: provider.isDownloadingForm16 ? null : _downloadForm16,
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



// ---------------- View ----------------

class SalaryTemplatesView extends StatelessWidget {
  const SalaryTemplatesView({super.key, required this.provider});

  final SalaryProvider provider;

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

  String _dash(String v) => v.isEmpty ? '—' : v;

  String _dateTime(DateTime? d) {
    if (d == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '${two(d.day)}-${two(d.month)}-${d.year} • '
        '${two(hour)}:${two(d.minute)} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(label, style: _text(13, color: AppColors.muted)),
        ),
        Expanded(
          flex: 6,
          child: Text(value, style: _text(13, weight: FontWeight.w700)),
        ),
      ],
    ),
  );

  Widget _box(Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    if (provider.isTemplatesLoading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (provider.templatesError != null) {
      return _box(Text(provider.templatesError!, style: _text(13)));
    }
    if (provider.templates.isEmpty) {
      return _box(Text('No salary structures found', style: _text(13)));
    }

    return Column(
      children: [
        for (final t in provider.templates)
          _box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.name,
                        style: _text(16, weight: FontWeight.w800),
                      ),
                    ),
                    if (t.isDefault)
                      Text(
                        'Default',
                        style: _text(
                          11,
                          weight: FontWeight.w800,
                          color: AppColors.appColor,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _row('Structure type', _dash(t.structureType)),
                _row('Structure by', _dash(t.structureBy)),
                _row('Description', _dash(t.description)),
                _row('Action by', _dash(t.actionBy)),
                _row('Action at', _dateTime(t.updatedAt)),
                // const Divider(height: 20, color: AppColors.border),
                // for (final line in t.lines) _row(line.name, line.rule),
              ],
            ),
          ),
      ],
    );
  }
}
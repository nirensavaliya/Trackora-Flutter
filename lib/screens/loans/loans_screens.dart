import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/loans/provider/loan_provider.dart';

import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_loader.dart';
import '../../core/widgets/common_textfild.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../data/models/loans_model.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _red = Color(0xFFBA3030);

String _money(double? v) => v == null
    ? '-'
    : '₹${v.toStringAsFixed(2).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';

TextStyle _style(double size, {Color? color, String? font}) => TextStyle(
  fontFamily: font ?? FontFamily.poppinsMedium,
  fontSize: size,
  color: color ?? AppColors.textDark,
);

BoxDecoration _card([double radius = 14]) => BoxDecoration(
  color: AppColors.cardWhite,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.border),
);

Widget _detail(String label, String value, {bool highlight = false}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(label, style: _style(10, color: AppColors.textGrey)),
    const SizedBox(height: 4),
    Text(
      value,
      style: _style(
        highlight ? 15 : 12,
        color: highlight ? AppColors.appColor : null,
        font: FontFamily.poppinsSemiBold,
      ),
    ),
  ],
);

Widget _pair(Widget left, Widget right) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(child: left),
    const SizedBox(width: 12),
    Expanded(child: right),
  ],
);

Widget _badge(String status) {
  final (Color fg, Color bg) = switch (status.toLowerCase()) {
    'approved' ||
    'active' => (const Color(0xFF16834A), const Color(0xFFE8F7EE)),
    'paid' || 'closed' => (const Color(0xFF167A69), const Color(0xFFE4F5F1)),
    'rejected' || 'cancelled' => (_red, const Color(0xFFFFEEEE)),
    _ => (const Color(0xFFB7791F), const Color(0xFFFFF5DF)),
  };

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      status.toUpperCase(),
      style: _style(9, color: fg, font: FontFamily.poppinsBold),
    ),
  );
}

class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<LoanProvider>().fetchLoans(),
    );
  }

  void _openRequest() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _RequestLoanDialog(provider: context.read<LoanProvider>()),
    );
  }

  void _openDetail(Loan loan) {
    final request = context.read<LoanProvider>().fetchLoan(loan.id);
    showDialog(
      context: context,
      builder: (_) => _LoanDetailDialog(request: request),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<LoanProvider>();

    return DefaultTabController(
      length: 2,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            appBar: WorkforceAppBar(
              title: 'Loans',
              showAction: false,
              onTap: () {},
            ),
            body: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
                child: Column(
                  children: [
                    _tabs(),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 42,
                        child: ElevatedButton(
                          onPressed: _openRequest,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.appColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: Text(
                            'Request loan',
                            style: _style(
                              12,
                              color: Colors.white,
                              font: FontFamily.poppinsSemiBold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _list(
                            p,
                            p.active,
                            'No active loans',
                            'Request one using the button above.',
                          ),
                          _list(
                            p,
                            p.past,
                            'No past loans',
                            'Your past loans will appear here.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (p.isLoading) const Positioned.fill(child: AppLoaderOverlay()),
        ],
      ),
    );
  }

  Widget _tabs() {
    return Container(
      height: 48,
      decoration: _card(16),
      child: TabBar(
        dividerColor: Colors.transparent,
        indicatorColor: AppColors.appColor,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        labelColor: AppColors.appColor,
        unselectedLabelColor: AppColors.textGrey,
        labelStyle: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 12,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: FontFamily.poppinsMedium,
          fontSize: 12,
        ),
        tabs: const [
          Tab(text: 'Active'),
          Tab(text: 'Past'),
        ],
      ),
    );
  }

  Widget _list(LoanProvider p, List<Loan> loans, String title, String hint) {
    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: p.fetchLoans,
      child: LayoutBuilder(
        builder: (context, box) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (p.error != null)
              TextButton(
                onPressed: p.fetchLoans,
                child: Text(
                  '${p.error}\nTap to retry',
                  textAlign: TextAlign.center,
                ),
              )
            else if (loans.isEmpty && !p.isLoading)
              Container(
                height: box.maxHeight,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(20),
                decoration: _card(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_balance_outlined,
                      size: 35,
                      color: AppColors.appColor,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: _style(14, font: FontFamily.poppinsSemiBold),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      hint,
                      textAlign: TextAlign.center,
                      style: _style(11, color: AppColors.textGrey),
                    ),
                  ],
                ),
              ),
            for (final loan in loans) _loanCard(loan),
          ],
        ),
      ),
    );
  }

  Widget _loanCard(Loan loan) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: _card(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
            child: Row(
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: AppColors.appColor.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.account_balance_outlined,
                    size: 19,
                    color: AppColors.appColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    loan.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _style(13, font: FontFamily.poppinsBold),
                  ),
                ),
                const SizedBox(width: 8),
                _badge(loan.status),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(13),
            child: _pair(
              _detail('Loan amount', _money(loan.principal)),
              _detail('Outstanding', _money(loan.outstanding), highlight: true),
            ),
          ),
          Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 9, 13, 10),
            child: Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: () => _openDetail(loan),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.appColor,
                  side: BorderSide(
                    color: AppColors.appColor.withValues(alpha: 0.3),
                  ),
                  minimumSize: const Size(58, 30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'View',
                  style: _style(
                    11,
                    color: AppColors.appColor,
                    font: FontFamily.poppinsSemiBold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoanDetailDialog extends StatelessWidget {
  const _LoanDetailDialog({required this.request});

  final Future<Loan> request;

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'Loan detail',
      maxWidth: 460,
      child: FutureBuilder<Loan>(
        future: request,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text(
              'Could not load: ${snapshot.error}',
              style: _style(12, color: _red),
            );
          }
          final loan = snapshot.data;
          if (loan == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              _pair(
                _detail('Amount', _money(loan.principal)),
                _detail(
                  'Outstanding',
                  _money(loan.outstanding),
                  highlight: true,
                ),
              ),
              _pair(
                _detail(
                  'Interest rate',
                  loan.interestRate == null ? '-' : '${loan.interestRate}%',
                ),
                _detail('EMI', _money(loan.emiAmount)),
              ),
              _detail('Tenure', '${loan.tenureMonths ?? '-'} months'),
              Divider(height: 1, color: AppColors.border),
              Text(
                'EMI schedule',
                style: _style(12, font: FontFamily.poppinsSemiBold),
              ),
              if (loan.schedule.isEmpty)
                Text(
                  'No schedule available yet.',
                  style: _style(11, color: AppColors.textGrey),
                ),
              for (final i in loan.schedule)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: _card(10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _detail(
                          i.month != null && i.month! >= 1 && i.month! <= 12
                              ? '${_months[i.month! - 1]} ${i.year ?? ''}'
                              : '-',
                          _money(i.amount),
                        ),
                      ),
                      _badge(i.status),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RequestLoanDialog extends StatefulWidget {
  const _RequestLoanDialog({required this.provider});

  final LoanProvider provider;

  @override
  State<_RequestLoanDialog> createState() => _RequestLoanDialogState();
}

class _RequestLoanDialogState extends State<_RequestLoanDialog> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _interest = TextEditingController(text: '0');
  final _tenure = TextEditingController();
  final _note = TextEditingController();
  LoanType _type = LoanType.loan;
  late final List<DateTime> _starts = List.generate(
    12,
    (i) => DateTime(DateTime.now().year, DateTime.now().month + i),
  );
  late DateTime _start = _starts[1];
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_amount, _interest, _tenure, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !_form.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });

    final failure = await widget.provider.requestLoan(
      type: _type,
      principal: double.parse(_amount.text.trim()),
      interestRate: double.parse(_interest.text.trim()),
      tenureMonths: int.parse(_tenure.text.trim()),
      start: _start,
      note: _note.text.trim(),
    );
    if (!mounted) return;

    if (failure != null) {
      setState(() {
        _sending = false;
        _error = failure;
      });
      return;
    }

    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Loan requested'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _field(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [AppDialogLabel(label), const SizedBox(height: 8), child],
  );

  Widget _number(
    String label,
    TextEditingController c,
    num min,
    num max, {
    bool whole = false,
  }) => _field(
    label,
    CommonTextField(
      controller: c,
      hintText: '',
      fontSize: 13,
      textInputType: TextInputType.numberWithOptions(decimal: !whole),
      textInputAction: TextInputAction.next,
      validator: (v) {
        final text = (v ?? '').trim();
        final n = whole ? int.tryParse(text) : double.tryParse(text);
        return n == null || n < min || n > max ? 'Enter $min to $max' : null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(11),
    );

    return PopScope(
      canPop: !_sending,
      child: AppDialogShell(
        title: 'Request loan',
        maxWidth: 460,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              SegmentedButton<LoanType>(
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.appColor,
                  selectedForegroundColor: Colors.white,
                  side: BorderSide(color: AppColors.border),
                ),
                segments: [
                  for (final t in LoanType.values)
                    ButtonSegment(value: t, label: Text(t.label)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              _number('Amount (₹) *', _amount, 1, 100000000),
              _pair(
                _number('Interest rate (%) *', _interest, 0, 100),
                _number('Tenure (months) *', _tenure, 1, 120, whole: true),
              ),
              _field(
                'Start month',
                DropdownButtonFormField<DateTime>(
                  initialValue: _start,
                  isExpanded: true,
                  decoration: appDialogFieldDecoration(),
                  style: _style(12),
                  items: [
                    for (final d in _starts)
                      DropdownMenuItem(
                        value: d,
                        child: Text('${_months[d.month - 1]} ${d.year}'),
                      ),
                  ],
                  onChanged: (d) => _start = d!,
                ),
              ),
              _field(
                'Note',
                CommonTextField(
                  controller: _note,
                  hintText: '',
                  fontSize: 13,
                  maxLine: 3,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                ),
              ),
              if (_error != null) Text(_error!, style: _style(12, color: _red)),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                children: [
                  OutlinedButton(
                    onPressed: _sending ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.appColor,
                      side: BorderSide(color: AppColors.border),
                      shape: shape,
                    ),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: _sending ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.appColor,
                      foregroundColor: Colors.white,
                      shape: shape,
                    ),
                    child: Text(_sending ? 'Requesting...' : 'Request loan'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

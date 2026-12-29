import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_loader.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../screens/Employee/Provider/employee_provider.dart';
import '../../data/models/earnings_model.dart';
import 'Provider/earnings_provider.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  String? selectedEmployeeId;

  static const Color _border = Color(0xFFE5ECEA);
  static const Color _textColor = Color(0xFF26332F);
  static const Color _grey = Color(0xFF788681);

  late final TextEditingController _monthController;

  @override
  void initState() {
    super.initState();

    _monthController = TextEditingController(
      text: DateTime.now().month.toString(),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<EarningsProvider>().loadEmployees(
        employeeProvider: context.read<EmployeeProvider>(),
      );
    });
  }

  @override
  void dispose() {
    _monthController.dispose();
    super.dispose();
  }

  String _money(double amount) {
    final rounded = amount.round();
    final isNegative = rounded < 0;
    final value = rounded.abs().toString();

    if (value.length <= 3) {
      return '${isNegative ? '-' : ''}₹$value';
    }

    final lastThree = value.substring(value.length - 3);
    final remaining = value.substring(0, value.length - 3);

    final groups = <String>[];

    for (int i = remaining.length; i > 0; i -= 2) {
      final start = (i - 2).clamp(0, remaining.length);
      groups.insert(0, remaining.substring(start, i));
    }

    return '${isNegative ? '-' : ''}₹${groups.join(',')},$lastThree';
  }

  EarningsModel? _selectedEarnings(EarningsProvider provider) {
    if (selectedEmployeeId == null) return null;

    return provider.getEmployeeEarnings(selectedEmployeeId!);
  }

  Future<void> _changePeriod({int? year, int? month}) async {
    await context.read<EarningsProvider>().changePeriod(
      year: year,
      month: month,
    );
  }

  Future<void> _changeEmployee(String employeeId) async {
    setState(() {
      selectedEmployeeId = employeeId;
    });

    final provider = context.read<EarningsProvider>();

    // Use cached data if already available.
    if (provider.getEmployeeEarnings(employeeId) != null) return;

    await provider.fetchEarnings(employeeId: employeeId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7F6),
      appBar: WorkforceAppBar(
        title: 'Earnings',
        onTap: null,
        showAction: false,
      ),
      body: Consumer<EarningsProvider>(
        builder: (context, provider, child) {
          final isLoading =
              provider.isLoadingEmployees || provider.isLoadingEarnings;

          Widget content;

          if (provider.isLoadingEmployees && provider.employeeOptions.isEmpty) {
            content = const SizedBox.expand();
          } else if (provider.employeeOptions.isEmpty) {
            content = _buildError(
              provider.employeeLoadError ?? 'No employees found.',
              () => provider.loadEmployees(
                employeeProvider: context.read<EmployeeProvider>(),
              ),
            );
          } else {
            // Ensure selected employee is valid.
            if (selectedEmployeeId == null ||
                !provider.employeeOptions.any(
                  (employee) => employee.id == selectedEmployeeId,
                )) {
              selectedEmployeeId = provider.defaultEmployeeId;
            }

            final earnings = _selectedEarnings(provider);

            content = RefreshIndicator(
              onRefresh: () => provider.loadAllEmployeeEarnings(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: [
                  _buildFilters(provider),

                  const SizedBox(height: 16),

                  if (provider.errorMessage != null && earnings == null)
                    _buildError(
                      provider.errorMessage!,
                      () => provider.fetchEarnings(
                        employeeId: selectedEmployeeId!,
                      ),
                    ),

                  if (earnings != null) ...[
                    _buildSummary(earnings),

                    if (earnings.overtimeEnabled) ...[
                      const SizedBox(height: 16),
                      OvertimeCard(
                        key: ValueKey(
                          '$selectedEmployeeId-${provider.selectedYear}-'
                              '${provider.selectedMonth}-${earnings.period?.overtimeHours}',
                        ),
                        initialHours: earnings.period?.overtimeHours ?? 0,
                        ratePerHour: earnings.overtimeRatePerHour,
                        onSave: (hours) => provider.saveOvertime(
                          employeeId: selectedEmployeeId!,
                          year: provider.selectedYear,
                          month: provider.selectedMonth,
                          hours: hours,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    _buildComponents(earnings),

                    const SizedBox(height: 16),

                    _buildLedger(earnings),
                  ] else if (!isLoading && provider.errorMessage == null) ...[
                    _buildEmptyState(
                      'No earnings available',
                      'Earnings details are not available for this employee and period.',
                      Icons.account_balance_wallet_outlined,
                    ),
                  ],
                ],
              ),
            );
          }

          return Stack(
            fit: StackFit.expand,
            children: [content, if (isLoading) const AppLoaderOverlay()],
          );
        },
      ),
    );
  }

  // FILTERS

  Widget _buildFilters(EarningsProvider provider) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _filterLabel('Employee'),
              const SizedBox(height: 6),
              _dropdown<String>(
                value: selectedEmployeeId,
                items: provider.employeeOptions.map((employee) {
                  return DropdownMenuItem<String>(
                    value: employee.id!,
                    child: Text(
                      provider.getEmployeeDisplayName(employee),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    _changeEmployee(value);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: _buildYearFilter(provider)),
        const SizedBox(width: 8),
        Expanded(flex: 2, child: _buildMonthFilter(provider)),
      ],
    );
  }

  Widget _buildYearFilter(EarningsProvider provider) {
    final currentYear = DateTime.now().year;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _filterLabel('Year'),
        const SizedBox(height: 6),
        _dropdown<int>(
          value: provider.selectedYear,
          items: List.generate(10, (index) {
            final year = currentYear - 5 + index;

            return DropdownMenuItem(value: year, child: Text('$year'));
          }),
          onChanged: (value) {
            if (value != null) {
              _changePeriod(year: value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildMonthFilter(EarningsProvider provider) {
    const months = [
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _filterLabel('Month'),
        const SizedBox(height: 6),
        _dropdown<int>(
          value: provider.selectedMonth,
          items: List.generate(12, (index) {
            return DropdownMenuItem(
              value: index + 1,
              child: Text(months[index]),
            );
          }),
          onChanged: (value) {
            if (value != null && value != provider.selectedMonth) {
              _changePeriod(month: value);
            }
          },
        ),
      ],
    );
  }

  Widget _filterLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _grey,
      ),
    );
  }

  Widget _dropdown<T>({
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _grey),
          style: const TextStyle(
            fontSize: 13,
            color: _textColor,
            fontWeight: FontWeight.w500,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  // SUMMARY CARDS

  Widget _buildSummary(EarningsModel earnings) {
    final cards = [
      {
        'title': 'Gross',
        'amount': earnings.monthlySalary,
        'background': const Color(0xFFE1F3EB),
        'accent': const Color(0xFF267858),
        'icon': Icons.account_balance_wallet_outlined,
      },
      {
        'title': 'Additions',
        'amount': earnings.otherAdditions,
        'background': const Color(0xFFECE8FC),
        'accent': const Color(0xFF6651B1),
        'icon': Icons.add_circle_outline_rounded,
      },
      {
        'title': 'Deductions',
        'amount': earnings.deductedTotal,
        'background': const Color(0xFFFFECDD),
        'accent': const Color(0xFFAA6525),
        'icon': Icons.remove_circle_outline_rounded,
      },
      {
        'title': 'Net pay',
        'amount': earnings.netPay,
        'background': const Color(0xFFE2EDFC),
        'accent': const Color(0xFF34699F),
        'icon': Icons.payments_outlined,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Salary overview',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _textColor,
          ),
        ),

        const SizedBox(height: 10),

        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 650 ? 4 : 2;

            return GridView.builder(
              itemCount: cards.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.85,
              ),
              itemBuilder: (context, index) {
                final card = cards[index];

                return _summaryCard(
                  card['title'] as String,
                  card['amount'] as double,
                  card['background'] as Color,
                  card['accent'] as Color,
                  card['icon'] as IconData,
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _summaryCard(
    String title,
    double amount,
    Color background,
    Color accent,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _money(amount),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }


  // DYNAMIC COMPONENT BREAKDOWN

  Widget _buildComponents(EarningsModel earnings) {
    final components = earnings.components
        .where((component) => component.enabled)
        .toList();

    final incomeComponents = components
        .where((component) => !component.isDeduction)
        .toList();

    final deductionComponents = components
        .where((component) => component.isDeduction)
        .toList();

    // Fallback when the API does not return salary components.
    if (components.isEmpty) {
      if (earnings.monthlySalary > 0) {
        incomeComponents.add(
          EarningsComponent(
            key: 'basic_salary',
            label: 'Basic Salary',
            amount: earnings.monthlySalary,
            kind: 'earning',
            enabled: true,
          ),
        );
      }

      if (earnings.overtime > 0) {
        incomeComponents.add(
          EarningsComponent(
            key: 'overtime',
            label: 'Overtime',
            amount: earnings.overtime,
            kind: 'earning',
            enabled: true,
          ),
        );
      }

      if (earnings.bonus > 0) {
        incomeComponents.add(
          EarningsComponent(
            key: 'bonus',
            label: 'Bonus',
            amount: earnings.bonus,
            kind: 'earning',
            enabled: true,
          ),
        );
      }

      if (earnings.adjustments > 0) {
        incomeComponents.add(
          EarningsComponent(
            key: 'adjustments',
            label: 'Adjustments',
            amount: earnings.adjustments,
            kind: 'earning',
            enabled: true,
          ),
        );
      }

      // Use additions only when the individual income fields are unavailable.
      if (incomeComponents.length == 1 &&
          earnings.overtime == 0 &&
          earnings.bonus == 0 &&
          earnings.adjustments == 0 &&
          earnings.additions > 0) {
        incomeComponents.add(
          EarningsComponent(
            key: 'additions',
            label: 'Other Additions',
            amount: earnings.additions,
            kind: 'earning',
            enabled: true,
          ),
        );
      }

      if (earnings.pf > 0) {
        deductionComponents.add(
          EarningsComponent(
            key: 'pf',
            label: 'Provident Fund (PF)',
            amount: earnings.pf,
            kind: 'deduct',
            enabled: true,
          ),
        );
      }

      if (earnings.tax > 0) {
        deductionComponents.add(
          EarningsComponent(
            key: 'tax',
            label: 'Tax',
            amount: earnings.tax,
            kind: 'deduct',
            enabled: true,
          ),
        );
      }

      if (earnings.employeeTax > 0) {
        deductionComponents.add(
          EarningsComponent(
            key: 'employee_tax',
            label: 'Employee Tax',
            amount: earnings.employeeTax,
            kind: 'deduct',
            enabled: true,
          ),
        );
      }

      if (earnings.leaveDeduction > 0) {
        deductionComponents.add(
          EarningsComponent(
            key: 'leave_deduction',
            label: 'Leave Deduction',
            amount: earnings.leaveDeduction,
            kind: 'deduct',
            enabled: true,
          ),
        );
      }
    }

    return _sectionCard(
      title: 'Salary Components',
      subtitle: 'Complete monthly income and deduction breakdown',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _componentTableHeader(),

          if (incomeComponents.isEmpty)
            const SizedBox.shrink()
          else
            ...incomeComponents.map(
              (component) => _componentTableRow(
                component.label,
                component.amount,
                amountColor: const Color(0xFF267858),
              ),
            ),

          if (deductionComponents.isEmpty)
            const SizedBox.shrink()
          else
            ...deductionComponents.map(
              (component) => _componentTableRow(
                component.label,
                -component.amount,
                amountColor: const Color(0xFFB66C36),
              ),
            ),
          // Net Pay
          _componentTableRow('Net Pay', earnings.netPay, isNetPay: true),
        ],
      ),
    );
  }

  Widget _componentTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8F7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              'Component',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _grey,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Amount',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _grey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _componentTableRow(
    String label,
    double amount, {
    bool isTotal = false,
    bool isNetPay = false,
    Color? amountColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _border, width: 0.7)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isNetPay || isTotal
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: _textColor,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _money(amount),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isNetPay || isTotal
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: isNetPay
                    ? AppColors.appColor
                    : amountColor ?? _textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // DYNAMIC LEDGER

  Widget _buildLedger(EarningsModel earnings) {
    final ledger = earnings.ledger;

    return _sectionCard(
      title: 'Ledger',
      subtitle: 'Monthly salary transactions and deductions',
      child: ledger.isEmpty
          ? _buildEmptyState(
              'No ledger entries',
              'There are no ledger details available for this month.',
              Icons.receipt_long_outlined,
            )
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8F7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'When',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _grey,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Type',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _grey,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Note',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _grey,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Amount',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ...ledger.map(
                  (item) => Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                _formatDate(item.when),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textColor,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                item.type,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textColor,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                item.note,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textColor,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                _money(item.amount),
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: _border),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  String _formatDate(String value) {
    if (value.isEmpty) return '-';

    try {
      final date = DateTime.tryParse(value);
      if (date == null) return value;

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return value;
    }
  }

  // COMMON SECTION CARD

  Widget _sectionCard({
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _textColor,
            ),
          ),

          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: _grey)),
          ],

          const SizedBox(height: 12),

          child,
        ],
      ),
    );
  }

  // EMPTY STATE

  Widget _buildEmptyState(String title, String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 27),
      child: Column(
        children: [
          Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4F1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 27, color: AppColors.appColor),
          ),

          const SizedBox(height: 12),

          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _textColor,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 5),

          Text(
            message,
            style: const TextStyle(fontSize: 11, color: _grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ERROR STATE

  Widget _buildError(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 38,
              color: Colors.redAccent,
            ),

            const SizedBox(height: 10),

            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _grey),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class OvertimeCard extends StatefulWidget {
  const OvertimeCard({
    super.key,
    required this.initialHours,
    required this.ratePerHour,
    required this.onSave,
  });

  final double initialHours;
  final double ratePerHour;

  /// Returns null on success, or an error message.
  final Future<String?> Function(double hours) onSave;

  @override
  State<OvertimeCard> createState() => _OvertimeCardState();
}

class _OvertimeCardState extends State<OvertimeCard> {
  static const double _maxHours = 400;

  late final TextEditingController _controller;
  String? _inputError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.initialHours));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _format(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  Future<void> _save() async {
    final hours = double.tryParse(_controller.text.trim());

    if (hours == null || hours < 0 || hours > _maxHours) {
      setState(() => _inputError = 'Enter hours from 0 to 400');
      return;
    }

    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _inputError = null;
      _isSaving = true;
    });

    final error = await widget.onSave(hours);

    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Overtime hours saved')),
    );

    if (mounted) setState(() => _isSaving = false);
  }

  OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5ECEA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Overtime this month',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF26332F),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Hours',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF788681),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _controller,
            enabled: !_isSaving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              isDense: true,
              errorText: _inputError,
              contentPadding: const EdgeInsets.all(14),
              enabledBorder: _inputBorder(const Color(0xFFE5ECEA)),
              disabledBorder: _inputBorder(const Color(0xFFE5ECEA)),
              focusedBorder: _inputBorder(AppColors.appColor),
              errorBorder: _inputBorder(Colors.redAccent),
              focusedErrorBorder: _inputBorder(Colors.redAccent),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: _isSaving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: Text(_isSaving ? 'Saving...' : 'Save hours'),
          ),
          const SizedBox(height: 6),
          Text(
            'Rate ₹${_format(widget.ratePerHour)} / hour',
            style: const TextStyle(fontSize: 12, color: Color(0xFF788681)),
          ),
        ],
      ),
    );
  }
}

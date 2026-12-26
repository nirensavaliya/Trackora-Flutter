import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';

import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_loader.dart';
import '../../core/widgets/workforce_app_bar.dart';
import 'Provider/earnings_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class EarningsScreen extends StatefulWidget {
  final List<EarningsEmployeeOption> employees;
  final String? initialEmployeeId;
  final String? userRole;

  const EarningsScreen({
    super.key,
    this.employees = const [],
    this.initialEmployeeId,
    this.userRole,
  });

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  // ------------------------------------------------------------
  // ROLE CHECK
  // ------------------------------------------------------------

  bool get isAdminOrHR {
    final role =
        (widget.userRole ??
                GetStorageData.readString(
                  GetStorageData.userType,
                )?.toString() ??
                '')
            .toUpperCase();

    return role == 'ADMIN' || role == 'HR';
  }

  // ------------------------------------------------------------
  // INIT
  // ------------------------------------------------------------

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (isAdminOrHR) {
        loadEmployees();
      }
    });
  }

  static String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty || parts.first == '-') return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // ------------------------------------------------------------
  // LOAD EMPLOYEES
  // ------------------------------------------------------------

  Future<void> loadEmployees() async {
    if (!mounted) return;

    final earningsProvider = context.read<EarningsProvider>();
    final employeeProvider = context.read<EmployeeProvider>();

    await earningsProvider.loadEmployees(
      employeeProvider: employeeProvider,
      employees: widget.employees,
    );
  }

  // ------------------------------------------------------------
  // FORMAT AMOUNT
  // ------------------------------------------------------------

  String formatAmount(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  // ------------------------------------------------------------
  // MONTH NAME
  // ------------------------------------------------------------

  String getMonthName(int month) {
    return [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ][month - 1];
  }

  // ------------------------------------------------------------
  // UPDATE OVERTIME DIALOG
  // ------------------------------------------------------------

  Future<void> showOvertimeDialog(EarningsEmployeeOption employee) async {
    final provider = context.read<EarningsProvider>();

    final earnings = provider.employeeEarnings[employee.id];

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _OvertimeDialog(
          employee: employee,
          initialHours: earnings?.period?.overtimeHours ?? 0,
          overtimeRate: earnings?.employee?.overtimeRatePerHour ?? 0,
          year: provider.selectedYear,
          month: provider.selectedMonth,
          formatAmount: formatAmount,
        );
      },
    );

    if (!mounted || result != true) return;

    Fluttertoast.showToast(
      msg: 'Overtime updated successfully',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.appColor,
      textColor: Colors.white,
    );
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Consumer<EarningsProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          backgroundColor: const Color(0xffF5F7FA),

          appBar: WorkforceAppBar(
            title: 'Overtime Management',
            onTap: null,
            showAction: false,
          ),

          body: Stack(
            fit: StackFit.expand,
            children: [
              !isAdminOrHR
                  ? const Center(
                      child: Text(
                        'You do not have permission to manage overtime.',
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadEmployees,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Employee List',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xff172033),
                                  ),
                                ),
                              ),
                              Text(
                                '${provider.employeeOptions.length} Employees',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xff6B7280),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          ...provider.employeeOptions.map(
                            (employee) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _buildEmployeeCard(employee, provider),
                            ),
                          ),
                        ],
                      ),
                    ),

              // BODY ONLY LOADING OVERLAY
              if (provider.isLoadingEmployees)
                const Positioned.fill(child: AppLoaderOverlay()),
            ],
          ),
        );
      },
    );
  }

  // EMPLOYEE CARD
  Widget _buildEmployeeCard(
    EarningsEmployeeOption employee,
    EarningsProvider provider,
  ) {
    final earnings = provider.employeeEarnings[employee.id];

    final overtimeHours = earnings?.period?.overtimeHours ?? 0;
    final overtimeRate = earnings?.employee?.overtimeRatePerHour ?? 0;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xffEAF3FC),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  _initials(employee.name),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff2675B8),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff172033),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Employee Code: ${employee.employeeCode}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xff6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xffF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _infoRow('Overtime Hours', '$overtimeHours hrs'),
                const SizedBox(height: 6),
                _infoRow('Rate Per Hour', formatAmount(overtimeRate)),
                const SizedBox(height: 6),
                _infoRow(
                  'Overtime Amount',
                  formatAmount(overtimeHours * overtimeRate),
                  valueColor: const Color(0xff16A36A),
                  isBold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: provider.isUpdatingOvertime
                  ? null
                  : () => showOvertimeDialog(employee),
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Update Overtime'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.appColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    String title,
    String value, {
    Color? valueColor,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: Color(0xff6B7280), fontSize: 13),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? const Color(0xff172033),
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // CARD DECORATION
  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xffE9EDF2)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.025),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

// ============================================================
// OVERTIME DIALOG
// Controller is owned and disposed by this dialog State.
// ============================================================

class _OvertimeDialog extends StatefulWidget {
  final EarningsEmployeeOption employee;
  final double initialHours;
  final double overtimeRate;
  final int year;
  final int month;
  final String Function(double) formatAmount;

  const _OvertimeDialog({
    required this.employee,
    required this.initialHours,
    required this.overtimeRate,
    required this.year,
    required this.month,
    required this.formatAmount,
  });

  @override
  State<_OvertimeDialog> createState() => _OvertimeDialogState();
}

class _OvertimeDialogState extends State<_OvertimeDialog> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();

    controller = TextEditingController(text: widget.initialHours.toString());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // UPDATE OVERTIME
  // ------------------------------------------------------------

  Future<void> updateOvertime(
    BuildContext dialogContext,
    EarningsProvider provider,
  ) async {
    final hours = double.tryParse(controller.text.trim());

    if (hours == null || hours < 0) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(
        const SnackBar(content: Text('Enter valid overtime hours')),
      );
      return;
    }

    final success = await provider.updateOvertime(
      employeeId: widget.employee.id,
      year: widget.year,
      month: widget.month,
      overtimeHours: hours,
    );

    if (!mounted || !dialogContext.mounted) return;

    if (success) {
      Navigator.pop(dialogContext, true);
    } else {
      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to update overtime'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Consumer<EarningsProvider>(
      builder: (dialogContext, provider, child) {
        return AppDialogShell(
          title: 'Update Overtime',
          showClose: !provider.isUpdatingOvertime,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.employee.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xff172033),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Employee Code: ${widget.employee.employeeCode}',
                style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
              ),
              const SizedBox(height: 18),
              const Text(
                'Enter total overtime hours for the selected month.',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  color: AppColors.textGrey,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 18),
              const AppDialogLabel('Overtime Hours'),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                enabled: !provider.isUpdatingOvertime,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: appDialogFieldDecoration(
                  hint: 'Enter overtime hours',
                ).copyWith(suffixText: 'Hours'),
              ),
              const SizedBox(height: 12),
              Text(
                'Rate per hour: ${widget.formatAmount(widget.overtimeRate)}',
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  color: AppColors.textGrey,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              AppDialogActions(
                cancelLabel: 'Cancel',
                primaryLabel: 'Save',
                busy: provider.isUpdatingOvertime,
                onCancel: provider.isUpdatingOvertime
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                onPrimary: provider.isUpdatingOvertime
                    ? null
                    : () => updateOvertime(dialogContext, provider),
              ),
            ],
          ),
        );
      },
    );
  }
}

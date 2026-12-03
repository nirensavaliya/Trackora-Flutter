
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/earnings_model.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_dialog.dart';
import 'Provider/earnings_provider.dart';

class EarningsEmployeeOption {
  final String id;
  final String name;
  final String employeeCode;

  EarningsEmployeeOption({
    required this.id,
    required this.name,
    required this.employeeCode,
  });
}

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
  late int selectedYear;
  late int selectedMonth;

  List<EarningsEmployeeOption> employeeOptions = [];

  final Map<String, EarningsModel> employeeEarnings = {};

  bool isLoadingEmployees = false;
  bool isLoadingEarnings = false;

  String? employeeLoadError;

  bool get isAdminOrHR {
    final role = (widget.userRole ??
        GetStorageData.readString(GetStorageData.userType)?.toString() ??
        '')
        .toUpperCase();

    return role == 'ADMIN' || role == 'HR';
  }

  String get monthName {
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
    ][selectedMonth - 1];
  }

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    selectedYear = now.year;
    selectedMonth = now.month;

    employeeOptions = widget.employees;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (isAdminOrHR) {
        loadEmployees();
      }
    });
  }

  // ------------------------------------------------------------
  // LOAD EMPLOYEES
  // ------------------------------------------------------------

  Future<void> loadEmployees() async {
    if (!mounted) return;

    setState(() {
      isLoadingEmployees = true;
      employeeLoadError = null;
      employeeEarnings.clear();
    });

    try {
      if (widget.employees.isNotEmpty) {
        employeeOptions = widget.employees;
      } else {
        final employeeProvider = context.read<EmployeeProvider>();

        await employeeProvider.getEmployees();

        if (!mounted) return;

        final employees = employeeProvider.employeeResponse?.data ?? [];

        employeeOptions = employees
            .where(
              (employee) =>
          employee.id != null && employee.id!.isNotEmpty,
        )
            .map(
              (employee) => EarningsEmployeeOption(
            id: employee.id!,
            name: employee.user?.name ?? 'Unknown Employee',
            employeeCode: employee.employeeCode ?? '-',
          ),
        )
            .toList();

        if (employeeOptions.isEmpty) {
          employeeLoadError =
              employeeProvider.errorMessage ?? 'No employees found.';
        }
      }

      if (mounted) {
        setState(() {});
      }

      if (employeeOptions.isNotEmpty) {
        await loadAllEmployeeEarnings();
      }
    } catch (e) {
      debugPrint('LOAD EMPLOYEES ERROR: $e');

      employeeLoadError = 'Unable to load employees. Please try again.';
    } finally {
      if (mounted) {
        setState(() {
          isLoadingEmployees = false;
        });
      }
    }
  }

  // ------------------------------------------------------------
  // LOAD EACH EMPLOYEE'S OVERTIME DATA
  // ------------------------------------------------------------

  Future<void> loadAllEmployeeEarnings() async {
    if (!mounted) return;

    setState(() {
      isLoadingEarnings = true;
      employeeEarnings.clear();
    });

    try {
      final provider = context.read<EarningsProvider>();

      for (final employee in employeeOptions) {
        if (!mounted) return;

        final success = await provider.fetchEarnings(
          employeeId: employee.id,
          year: selectedYear,
          month: selectedMonth,
        );

        if (!mounted) return;

        if (success && provider.earnings != null) {
          employeeEarnings[employee.id] = provider.earnings!;
        }

        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint('LOAD EMPLOYEE OVERTIME ERROR: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoadingEarnings = false;
        });
      }
    }
  }

  // ------------------------------------------------------------
  // CHANGE MONTH / YEAR
  // ------------------------------------------------------------

  Future<void> changePeriod({int? month, int? year}) async {
    setState(() {
      if (month != null) selectedMonth = month;
      if (year != null) selectedYear = year;
    });

    await loadAllEmployeeEarnings();
  }

  // ------------------------------------------------------------
  // FORMAT AMOUNT
  // ------------------------------------------------------------

  String formatAmount(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  // ------------------------------------------------------------
  // UPDATE OVERTIME DIALOG
  // ------------------------------------------------------------

  Future<void> showOvertimeDialog(
      EarningsEmployeeOption employee,
      ) async {
    final earnings = employeeEarnings[employee.id];

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _OvertimeDialog(
          employee: employee,
          initialHours: earnings?.period?.overtimeHours ?? 0,
          overtimeRate: earnings?.employee?.overtimeRatePerHour ?? 0,
          year: selectedYear,
          month: selectedMonth,
          formatAmount: formatAmount,
        );
      },
    );

    if (!mounted || result != true) return;

    final provider = context.read<EarningsProvider>();

    if (provider.earnings != null) {
      setState(() {
        employeeEarnings[employee.id] = provider.earnings!;
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Overtime updated successfully'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // ------------------------------------------------------------
  // MAIN SCREEN
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Overtime Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff172033),
        elevation: 0,
      ),
      body: !isAdminOrHR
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
                  '${employeeOptions.length} Employees',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xff6B7280),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (isLoadingEmployees)
              const Padding(
                padding: EdgeInsets.all(35),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (employeeOptions.isEmpty)
              _buildEmptyState()
            else ...[
                if (isLoadingEarnings)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: LinearProgressIndicator(),
                  ),
                ...employeeOptions.map(
                      (employee) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildEmployeeCard(employee),
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // EMPLOYEE CARD
  // ------------------------------------------------------------

  Widget _buildEmployeeCard(EarningsEmployeeOption employee) {
    final earnings = employeeEarnings[employee.id];

    final overtimeHours = earnings?.period?.overtimeHours ?? 0;
    final overtimeRate = earnings?.employee?.overtimeRatePerHour ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: const Color(0xffEAF3FC),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xff2675B8),
                  size: 25,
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
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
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
            child: Consumer<EarningsProvider>(
              builder: (context, provider, child) {
                return ElevatedButton.icon(
                  onPressed: provider.isUpdatingOvertime
                      ? null
                      : () => showOvertimeDialog(employee),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Update Overtime'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff2675B8),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // EMPTY STATE
  // ------------------------------------------------------------

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.only(top: 30),
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.people_outline_rounded,
            size: 55,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'No Employees Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xff172033),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            employeeLoadError ?? 'No employee records available.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: loadEmployees,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // COMMON INFO ROW
  // ------------------------------------------------------------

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
              style: const TextStyle(
                color: Color(0xff6B7280),
                fontSize: 13,
              ),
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

  // ------------------------------------------------------------
  // CARD DECORATION
  // ------------------------------------------------------------
  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: const Color(0xffE9EDF2),
      ),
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

    controller = TextEditingController(
      text: widget.initialHours.toString(),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> updateOvertime(
      BuildContext dialogContext,
      EarningsProvider provider,
      ) async {
    final hours = double.tryParse(controller.text.trim());

    if (hours == null || hours < 0) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(
        const SnackBar(
          content: Text('Enter valid overtime hours'),
        ),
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
          content: Text(
            provider.errorMessage ?? 'Failed to update overtime',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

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
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textGrey,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Enter total overtime hours for the selected month.',
                style: TextStyle(
                  fontFamily: 'Inter_Regular',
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
                ).copyWith(
                  suffixText: 'Hours',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Rate per hour: ${widget.formatAmount(widget.overtimeRate)}',
                style: const TextStyle(
                  fontFamily: 'Inter_Regular',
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';

import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/common_textfild.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';
import '../../data/models/employee_model.dart';
import 'package:trackora/core/constants/App_Font.dart';

import 'add_employee_screen.dart';

class EmployeeView extends StatefulWidget {
  const EmployeeView({super.key});

  @override
  State<EmployeeView> createState() => _EmployeeViewState();
}

class _EmployeeViewState extends State<EmployeeView> {

  @override
  Widget build(BuildContext context) {
    final employeeProvider = context.watch<EmployeeProvider>();
    final employees = employeeProvider.searchedEmployees;
    final loading =
        employeeProvider.isLoading || employeeProvider.isFilterLoading;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Employees',
        showAction: false,
        onTap:() {
        },
      ),
      body: DefaultTabController(
        length: 2,
        child: _TabRefresher(
          child: Column(
            children: [
              _buildEmployeeTabs(),
              Expanded(
                child: TabBarView(
                  children: [
                    // Tab 1: Employees
                    Stack(
                      children: [
                        Column(
                          children: [
                            _buildEmployeeActions(context),
                            _buildEmployeeSearch(employeeProvider),
                            _buildEmployeeFilters(employeeProvider),
                            Expanded(
                              child: employees.isEmpty && !loading
                                  ? const Center(
                                child: Text('No employees found'),
                              )
                                  : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: employees.length,
                                separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                                itemBuilder: (_, i) =>
                                    _EmployeeCard(employee: employees[i]),
                              ),
                            ),
                          ],
                        ),
                        if (loading) const AppLoaderOverlay(),
                      ],
                    ),
                    // Tab 2: Employee directory
                    const EmployeeDirectoryTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmployeeTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14,vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE5ECEA),
        ),
      ),
      child: TabBar(
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: AppColors.appColor,
        indicatorWeight: 3,
        labelColor: AppColors.appColor,
        unselectedLabelColor: AppColors.textGrey,
        labelStyle: const TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: FontFamily.poppinsMedium,
          fontSize: 12,
        ),
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Employees'),
          Tab(text: 'Employee directory'),
        ],
      ),
    );
  }

  Widget _buildEmployeeActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: () {
              Fluttertoast.showToast(
                msg: 'Employee Excel export coming soon',
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textDark,
              backgroundColor: AppColors.cardWhite,
              side: BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 12,
              ),
            ),
            child: const Text('Export Excel'),
          ),
          const SizedBox(width: 8),
          // ElevatedButton(
          //   onPressed: () => _showCreateEmployeeDialog(context),
          //   style: ElevatedButton.styleFrom(
          //     backgroundColor: AppColors.appColor,
          //     foregroundColor: AppColors.cardWhite,
          //     elevation: 0,
          //     shape: RoundedRectangleBorder(
          //       borderRadius: BorderRadius.circular(10),
          //     ),
          //     textStyle: const TextStyle(
          //       fontFamily: FontFamily.poppinsSemiBold,
          //       fontSize: 12,
          //     ),
          //   ),
          //   child: const Text('New employee'),
          // ),
          ElevatedButton(
            onPressed: () {
              context.read<EmployeeProvider>().clearForm();

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddEmployeeScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.appColor,
              foregroundColor: AppColors.cardWhite,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 12,
              ),
            ),
            child: const Text('New employee'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeFilters(EmployeeProvider provider) {
    final filters = EmployeeProvider.employeeFilters.keys.toList();

    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = provider.selectedFilter == filter;

          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => provider.selectFilter(filter),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected ? AppColors.appColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? AppColors.appColor
                      : const Color(0xFFE5ECEA),
                ),
              ),
              child: Text(
                '$filter (${provider.filterCounts[filter] ?? 0})',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsMedium,
                  fontSize: 10,
                  color: selected ? Colors.white : AppColors.textDark,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmployeeSearch(EmployeeProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: TextField(
        onChanged: provider.setSearchQuery,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsRegular,
          fontSize: 13,
          color: AppColors.textDark,
        ),
        decoration: InputDecoration(
          hintText: 'Search name, code, email, mobile...',
          hintStyle: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 12,
            color: AppColors.textGrey,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 20,
            color: AppColors.textGrey,
          ),
          suffixIcon: provider.searchQuery.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => provider.setSearchQuery(''),
          )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5ECEA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5ECEA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColors.appColor),
          ),
        ),
      ),
    );
  }
}

class DepartmentTab extends StatelessWidget {
  const DepartmentTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmployeeProvider>();
    final departments = provider.departmentResponse?.data ?? [];

    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: provider.getDepartment,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () =>
                    Fluttertoast.showToast(msg: 'Excel export coming soon'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textDark,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: _buttonShape,
                ),
                child: const Text('Export Excel', style: _buttonText),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _showNewDepartmentDialog(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  foregroundColor: Colors.white,
                  shape: _buttonShape,
                ),
                child: const Text('New department', style: _buttonText),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE5ECEA)),
            ),
            child: Column(
              children: [
                _row('Department', 'People', isHeader: true),
                if (departments.isEmpty && !provider.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No departments found'),
                  ),
                for (final department in departments)
                  _row(department.name ?? '-', '${department.count?.employees ?? 0}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static final _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
  );

  static const _buttonText = TextStyle(
    fontFamily: FontFamily.poppinsSemiBold,
    fontSize: 12,
  );

  Widget _row(String name, String people, {bool isHeader = false}) {
    final style = TextStyle(
      fontFamily: isHeader
          ? FontFamily.poppinsSemiBold
          : FontFamily.poppinsRegular,
      fontSize: isHeader ? 12 : 14,
      color: isHeader ? AppColors.textGrey : AppColors.textDark,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isHeader ? const Color(0xFFF5FAF9) : Colors.white,
        border: const Border(bottom: BorderSide(color: Color(0xFFEDF1F1))),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(name, style: style)),
          Expanded(child: Text(people, style: style)),
        ],
      ),
    );
  }

  void _showNewDepartmentDialog(BuildContext context) {
    final provider = context.read<EmployeeProvider>();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: provider,
        child: const CreateDepartmentDialog(),
      ),
    );
  }
}

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final name = employee.user?.name ?? '-';
    final (background, foreground) = AppColors.avatarPalette[
    name.codeUnits.fold<int>(0, (s, c) => s + c) %
        AppColors.avatarPalette.length];

    Widget line(IconData icon, String label, String? value) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.textGrey),
          const SizedBox(width: 8),
          Text(label, style: _text(12, color: AppColors.textGrey)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value == null || value.isEmpty ? '-' : value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _text(12),
            ),
          ),
        ],
      ),
    );
    void showPayrollDialog(BuildContext context, Employee employee) {
      final provider = context.read<EmployeeProvider>();
      provider.fillEmployeeData(employee);

      showDialog(
        context: context,
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: _PayrollDialog(employee: employee),
        ),
      );
    }


    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EDF3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: background,
                child: Text(_initials(name),
                    style: _text(14,
                        font: FontFamily.poppinsBold, color: foreground)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(15, font: FontFamily.poppinsBold)),
                    Text(employee.designation ?? '-',
                        style: _text(11, color: AppColors.textGrey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          line(Icons.badge_outlined, 'Employee code', employee.employeeCode),
          line(Icons.email_outlined, 'Email', employee.user?.email),
          line(Icons.phone_outlined, 'Mobile no', employee.mobile),
          line(Icons.apartment_outlined, 'Department', employee.department?.name),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                _CardActionButton(
                  label: 'Details',
                  onPressed: () => showEmployeeDetails(context, employee),
                ),
                _CardActionButton(
                  label: 'Pay',
                  onPressed: () => showPayrollDialog(context, employee),
                ),
                if (employee.user?.isActive ?? true)
                  _CardActionButton(
                    label: 'Deactivate',
                    onPressed: () => _deactivateEmployee(context, employee),
                  )
                else
                  const _InactivePill(),
              ],
            ),
          ),
        ],
      ),
    );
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
  Future<void> _deactivateEmployee(
      BuildContext context,
      Employee employee,
      ) async {
    final employeeId = employee.id;

    if (employeeId == null || employeeId.isEmpty) {
      Fluttertoast.showToast(
        msg: 'Employee ID not found',
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      return;
    }

    final provider = context.read<EmployeeProvider>();

    final confirm = await showAppConfirmDialog(
      context: context,
      title: 'Deactivate employee?',
      message:
      'Are you sure you want to deactivate '
          '${employee.user?.name ?? 'this employee'}?',
      confirmLabel: 'Deactivate',
      confirmColor: Colors.red,
    );

    if (confirm != true) {
      return;
    }

    final success = await provider.deactivateEmployee(employeeId);

    if (!context.mounted) return;

    if (success) {
      Fluttertoast.showToast(
        msg: 'Employee deactivated successfully',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
    } else if (provider.errorMessage != null) {
      Fluttertoast.showToast(
        msg: provider.errorMessage!,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }
  }
}

void showEmployeeDetails(BuildContext context, Employee employee) {
  showDialog(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: _DetailsList(employee: employee),
      ),
    ),
  );
}

class _DetailsList extends StatelessWidget {
  const _DetailsList({required this.employee});

  final Employee employee;

  static String _date(DateTime? d) {
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-${d.year}';
  }

  // Indian digit grouping: 198050 -> ₹1,98,050
  static String _money(num? amount) {
    if (amount == null) return '-';
    final digits = amount.round().toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d\d)+\d$)'),
          (m) => '${m[1]},',
    );
    return '₹$grouped';
  }

  // NOTICE_PERIOD -> Notice period
  static String? _label(String? value) {
    if (value == null || value.isEmpty) return null;
    final text = value.replaceAll('_', ' ').toLowerCase();
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final e = employee;
    final name = e.user?.name ?? '-';
    final (background, foreground) = AppColors.avatarPalette[
    name.codeUnits.fold<int>(0, (s, c) => s + c) %
        AppColors.avatarPalette.length];
    final initials = name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final aadhaar =
    e.aadhaarLast4 == null ? null : 'XXXX XXXX ${e.aadhaarLast4}';

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: background,
              child: Text(initials,
                  style: _style(16, FontFamily.poppinsBold, foreground)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: _style(17, FontFamily.poppinsBold)),
                  Text(
                    e.designation ?? '-',
                    style: _style(
                        12, FontFamily.poppinsRegular, AppColors.textGrey),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        _section('Work', [
          ('Status', e.status),
          ('Employee code', e.employeeCode),
          ('Punch code', e.punchCode),
          ('Joining date', _date(e.joinDate)),
          ('Department', e.department?.name),
          ('Sub department', e.subDepartmentName),
          ('Designation', e.designation),
          ('Business unit', e.businessUnitName),
          ('Location', e.branchName),
          ('Worker type', e.workerTypeName),
          ('Grade', e.grade),
          ('Reporting manager', e.reportingManager),
        ]),
        _section('Personal', [
          ('Email', e.user?.email),
          ('Mobile no', e.mobile),
          ('Date of birth', _date(e.dateOfBirth)),
          ('Aadhaar card no', aadhaar),
          ('PAN card no', e.pan),
        ]),
        _section('Records and pay', [
          (
          'Documents',
          '${e.documentsUploaded} uploaded, ${e.documentsApproved} approved'
          ),
          ('Updated on', _date(e.updatedAt?.toLocal())),
          ('Salary', _money(e.monthlySalary)),
        ]),
      ],
    );
  }

  static TextStyle _style(double size, String font,
      [Color color = AppColors.textDark]) =>
      TextStyle(fontFamily: font, fontSize: size, color: color);

  Widget _section(String title, List<(String, String?)> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(title, style: _style(13, FontFamily.poppinsSemiBold)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF5FAF9),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (final (label, value) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          label,
                          style: _style(12, FontFamily.poppinsRegular,
                              AppColors.textGrey),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: label == 'Status'
                            ? Align(
                          alignment: Alignment.centerRight,
                          child: _StatusPill(status: value),
                        )
                            : Text(
                          value == null || value.isEmpty ? '-' : value,
                          textAlign: TextAlign.right,
                          style: _style(12, FontFamily.poppinsMedium),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String? status;

  @override
  Widget build(BuildContext context) {
    final (label, background, color) = switch (status) {
      'ACTIVE' => ('Active', const Color(0xFFE3F5EC), const Color(0xFF047857)),
      'NOTICE_PERIOD' => (
      'Notice period',
      const Color(0xFFFEF3C7),
      const Color(0xFFA16207)
      ),
      _ => (
      _DetailsList._label(status) ?? '-',
      const Color(0xFFF1F5F9),
      const Color(0xFF475569)
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 11,
          color: color,
        ),
      ),
    );
  }
}

class _InactivePill extends StatelessWidget {
  const _InactivePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFF4D7A), width: 1.4),
      ),
      child: Text(
        'Inactive',
        style: TextStyle(
          fontFamily: FontFamily.poppinsBold,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: const Color(0xFFFF4D7A),
        ),
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF111827),
        minimumSize: const Size(96, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: FontFamily.poppinsBold,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CreateEmployeeDialog extends StatefulWidget {
  final Employee? employee;

  bool get isEdit => employee != null;
  const _CreateEmployeeDialog({super.key, this.employee});

  @override
  State<_CreateEmployeeDialog> createState() => _CreateEmployeeDialogState();
}

class _CreateEmployeeDialogState extends State<_CreateEmployeeDialog> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmployeeProvider>();
    final departments = provider.departmentResponse?.data ?? [];
    final departmentItems = [
      'None',
      ...departments
          .where((department) => department.name != null)
          .map((department) => department.name!)
          .where((name) => name.isNotEmpty),
    ];
    return AppDialogShell(
      title: widget.isEdit ? 'Edit employee' : 'New user',
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: FontFamily.poppinsRegular,
          color: AppColors.textDark,
          fontSize: 13,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeader(
                  icon: Icons.person_outline_rounded,
                  title: 'Basic information',
                  subtitle: 'Enter the employee account details',
                ),
                const SizedBox(height: 10),
                const AppDialogLabel('Name'),
                const SizedBox(height: 4),
                CommonTextField(
                  controller: provider.nameController,
                  hintText: 'Enter employee name',
                  fontSize: 15,
                  borderRadius: 13,
                  textInputAction: TextInputAction.next,
                  textInputType: TextInputType.text,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Name is required.";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 10),

                const AppDialogLabel('Email'),
                const SizedBox(height: 4),

                CommonTextField(
                  controller: provider.emailController,
                  hintText: 'Enter email',
                  fontSize: 15,
                  borderRadius: 13,
                  textInputType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Email is required.";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 10),

                const AppDialogLabel('Password'),
                const SizedBox(height: 4),

                CommonTextField(
                  controller: provider.passwordController,
                  hintText: 'Enter password',
                  fontSize: 15,
                  borderRadius: 13,
                  obscureText: provider.obscurePassword,
                  textInputAction: TextInputAction.next,
                  textInputType: TextInputType.text,
                  suffix: TextButton(
                    onPressed: () {
                      setState(() {
                        provider.obscurePassword = !provider.obscurePassword;
                      });
                    },
                    child: Text(
                      provider.obscurePassword ? 'SHOW' : 'HIDE',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        color: AppColors.textGrey,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Password Must Be Strong.";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppDialogLabel('Role'),
                          const SizedBox(height: 4),

                          _dropdownField(
                            value: provider.selectedRole,
                            items: const ['USER', 'HR', 'ADMIN'],
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please select role.';
                              }
                              return null;
                            },
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                provider.selectedRole = value;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppDialogLabel('Employee code'),
                          const SizedBox(height: 4),

                          CommonTextField(
                            controller: provider.employeeCodeController,
                            hintText: 'Enter code',
                            fontSize: 15,
                            borderRadius: 13,
                            textInputAction: TextInputAction.next,
                            textInputType: TextInputType.text,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return "Code is required.";
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                const AppDialogLabel('Department'),
                const SizedBox(height: 4),

                _dropdownField(
                  value:
                  departmentItems.contains(provider.selectedDepartmentName)
                      ? provider.selectedDepartmentName
                      : 'None',
                  items: departmentItems,
                  validator: (value) {
                    if (value == null || value.isEmpty || value == 'None') {
                      return 'Please select department.';
                    }
                    return null;
                  },
                  onChanged: (value) {
                    if (value == null) return;

                    if (value == 'None') {
                      provider.setDepartment(id: '', name: 'None');
                      return;
                    }

                    final selectedDepartment = departments.firstWhere(
                          (department) => department.name == value,
                    );

                    provider.setDepartment(
                      id: selectedDepartment.id ?? '',
                      name: selectedDepartment.name ?? 'None',
                    );
                  },
                ),

                const SizedBox(height: 14),

                _sectionHeader(
                  icon: Icons.work_outline_rounded,
                  title: 'Employment details',
                  subtitle: 'Set joining date and monthly salary',
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppDialogLabel('Join date'),
                          const SizedBox(height: 4),

                          InkWell(
                            onTap: _selectDate,
                            borderRadius: BorderRadius.circular(13),
                            child: Container(
                              height: 50,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFCFEFE),
                                border: Border.all(
                                  color: const Color(0xFFDCE5E4),
                                ),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${provider.selectedDate.day.toString().padLeft(2, '0')}/'
                                          '${provider.selectedDate.month.toString().padLeft(2, '0')}/'
                                          '${provider.selectedDate.year}',
                                      style: const TextStyle(
                                        fontFamily: FontFamily.poppinsRegular,
                                        color: AppColors.textDark,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                    color: AppColors.textDark,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppDialogLabel('Monthly salary'),
                          const SizedBox(height: 4),

                          _dialogTextField(
                            controller: provider.salaryController,
                            hint: 'Enter salary',
                            keyboardType: TextInputType.number,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                _sectionHeader(
                  icon: Icons.payments_outlined,
                  title: 'Payroll settings',
                  subtitle: 'Choose deductions and additional earnings',
                ),
                const SizedBox(height: 10),
                _PayrollEditOption(
                  title: 'PF deduct',
                  subtitle: 'Provident fund monthly salary par.',
                  value: provider.pfEnabled,
                  controller: provider.pfPercentController,
                  fieldLabel: 'PF %',
                  hint: '12',
                  onChanged: provider.setPf,
                ),

                const SizedBox(height: 10),

                _PayrollEditOption(
                  title: 'Tax (TDS) deduct',
                  subtitle: 'Salary + overtime + bonus par %.',
                  value: provider.taxEnabled,
                  controller: provider.taxPercentController,
                  fieldLabel: 'Tax %',
                  hint: '10',
                  onChanged: provider.setTax,
                ),

                const SizedBox(height: 10),

                _PayrollEditOption(
                  title: 'Employee tax deduct',
                  subtitle: 'Professional tax — fixed monthly amount.',
                  value: provider.employeeTaxEnabled,
                  controller: provider.employeeTaxAmountController,
                  fieldLabel: 'Monthly tax',
                  hint: '200',
                  onChanged: provider.setEmployeeTax,
                ),

                const SizedBox(height: 10),

                _PayrollEditOption(
                  title: 'Overtime add',
                  subtitle:
                  'Hours Earnings page par HR set kare. Rate × hours add thase.',
                  value: provider.overtimeEnabled,
                  controller: provider.overtimeRateController,
                  fieldLabel: 'Rate per hour',
                  hint: '150',
                  onChanged: provider.setOvertime,
                ),

                const SizedBox(height: 10),

                _PayrollEditOption(
                  title: 'Bonus add',
                  subtitle: 'Fixed monthly bonus, tick hoy to net ma add.',
                  value: provider.bonusEnabled,
                  controller: provider.bonusAmountController,
                  fieldLabel: 'Monthly bonus',
                  hint: '2000',
                  onChanged: provider.setBonus,
                ),

                const SizedBox(height: 14),
                AppDialogActions(
                  primaryLabel: widget.isEdit ? 'Save Payroll' : 'Create user',
                  busy: provider.isLoading,
                  onPrimary: widget.isEdit ? _updateEmployee : _createEmployee,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateEmployee() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final provider = context.read<EmployeeProvider>();

    final employeeId = widget.employee?.id;

    if (employeeId == null || employeeId.isEmpty) {
      Fluttertoast.showToast(
        msg: 'Employee ID not found',
        toastLength: Toast.LENGTH_SHORT,
      );
      return;
    }

    final success = await provider.updateEmployee(employeeId);

    if (!mounted) return;

    if (success) {
      Navigator.pop(context);

      Fluttertoast.showToast(
        msg: 'Employee updated successfully',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
    } else if (provider.errorMessage != null) {
      Fluttertoast.showToast(
        msg: provider.errorMessage!,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          height: 32,
          width: 32,
          decoration: BoxDecoration(
            color: AppColors.appColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.appColor, size: 17),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  color: AppColors.textDark,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  color: AppColors.textGrey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _selectDate() async {
    final provider = context.read<EmployeeProvider>();

    final date = await showDatePicker(
      context: context,
      initialDate: provider.selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      provider.setDate(date);
    }
  }

  Future<void> _createEmployee() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final provider = context.read<EmployeeProvider>();

    final success = await provider.createEmployee();

    if (!mounted) return;

    if (success) {
      Navigator.pop(context);

      Fluttertoast.showToast(
        msg: 'User created successfully',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
    } else {
      Fluttertoast.showToast(
        msg: provider.errorMessage ?? 'Something went wrong',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
    }
  }

  Widget _dialogTextField({
    required TextEditingController controller,
    String hint = '',
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return CommonTextField(
      controller: controller,
      hintText: hint,
      textInputType: keyboardType,
      validator: validator,
      inputFormatters: inputFormatters,
      fontSize: 15,
      borderRadius: 13,
      isTitle: false,
    );
  }

  Widget _dropdownField({
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) {
    return FormField<String>(
      initialValue: value,
      validator: validator,
      builder: (FormFieldState<String> state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFFFCFEFE),
                border: Border.all(
                  color: state.hasError ? Colors.red : const Color(0xFFDCE5E4),
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: value,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textDark,
                  ),
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    color: AppColors.textDark,
                    fontSize: 15,
                  ),
                  items: items.map((item) {
                    return DropdownMenuItem<String>(
                      value: item,
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          color: AppColors.textDark,
                          fontSize: 14,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    state.didChange(newValue);
                    onChanged(newValue);
                  },
                ),
              ),
            ),

            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 5),
                child: Text(
                  state.errorText!,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    color: Colors.red,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PayrollEditOption extends StatelessWidget {
  const _PayrollEditOption({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.controller,
    required this.fieldLabel,
    required this.hint,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  final TextEditingController controller;
  final String fieldLabel;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: value
              ? AppColors.appColor.withValues(alpha: 0.35)
              : const Color(0xFFDCE5E4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              onChanged(!value);
            },
            borderRadius: BorderRadius.circular(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: value,
                    onChanged: (checked) {
                      onChanged(checked ?? false);
                    },
                    activeColor: AppColors.appColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),

                const SizedBox(width: 9),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsBold,
                          color: AppColors.textDark,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          color: AppColors.textGrey,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (value) ...[
            const SizedBox(height: 10),

            Padding(
              padding: const EdgeInsets.only(left: 30),
              child: Text(
                fieldLabel,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  color: AppColors.textGrey,
                  fontSize: 11,
                ),
              ),
            ),

            const SizedBox(height: 6),

            Padding(
              padding: const EdgeInsets.only(left: 30),
              child: CommonTextField(
                controller: controller,
                hintText: hint,
                textInputType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                fontSize: 15,
                borderRadius: 13,
                isTitle: false,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PayrollDialog extends StatefulWidget {
  const _PayrollDialog({required this.employee});

  final Employee employee;

  @override
  State<_PayrollDialog> createState() => _PayrollDialogState();
}
class _PayrollDialogState extends State<_PayrollDialog> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmployeeProvider>();

    // Keep the current role selectable even if it is not one of the three
    final roles = <String>{'USER', 'HR', 'ADMIN', provider.selectedRole};

    // id -> name, including the employee's current department
    final departments = <String, String>{
      for (final d in provider.departmentResponse?.data ?? [])
        if (d.id != null && d.name != null) d.id!: d.name!,
    };
    if (provider.selectedDepartmentId.isNotEmpty) {
      departments.putIfAbsent(
        provider.selectedDepartmentId,
            () => provider.selectedDepartmentName,
      );
    }

    return AppDialogShell(
      title: 'Pay & Role - ${widget.employee.user?.name ?? 'Employee'}',
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppDialogLabel('Name'),
              const SizedBox(height: 4),
              _field(
                controller: provider.nameController,
                hint: 'Enter employee name',
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Enter at least 2 characters.'
                    : null,
              ),
              const SizedBox(height: 10),
              Text(
                "Branch, designation, manager and status are changed on the employee's Job tab (so the timeline records them).",
                style: _text(12, color: AppColors.title),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppDialogLabel('Role'),
                        const SizedBox(height: 4),
                        _dropdown(
                          value: provider.selectedRole,
                          items: {for (final r in roles) r: r},
                          onChanged: provider.setRole,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppDialogLabel('Employee code'),
                        const SizedBox(height: 4),
                        _field(
                          controller: provider.employeeCodeController,
                          hint: 'Enter code',
                          validator: (v) =>
                          (v ?? '').trim().length < 2
                              ? 'Enter at least 2 characters.'
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              const AppDialogLabel('Department'),
              const SizedBox(height: 4),
              _dropdown(
                value: provider.selectedDepartmentId.isEmpty
                    ? null
                    : provider.selectedDepartmentId,
                items: departments,
                hint: 'Select department',
                onChanged: (id) =>
                    provider.setDepartment(id: id, name: departments[id]!),
              ),
              const SizedBox(height: 10),

              const AppDialogLabel('Monthly salary'),
              const SizedBox(height: 4),
              _field(
                controller: provider.salaryController,
                hint: 'Enter salary',
                isNumber: true,
                validator: (v) => double.tryParse(v ?? '') == null
                    ? 'Enter a valid salary.'
                    : null,
              ),
              const SizedBox(height: 18),

              _heading('Payroll: tick what to deduct or add'),
              _PayrollEditOption(
                title: 'PF deduct',
                subtitle: 'Provident fund on monthly salary.',
                value: provider.pfEnabled,
                controller: provider.pfPercentController,
                fieldLabel: 'PF %',
                hint: '12',
                onChanged: provider.setPf,
              ),
              const SizedBox(height: 10),
              _PayrollEditOption(
                title: 'Tax (TDS) deduct',
                subtitle: 'Percent of salary + overtime + bonus.',
                value: provider.taxEnabled,
                controller: provider.taxPercentController,
                fieldLabel: 'Tax %',
                hint: '10',
                onChanged: provider.setTax,
              ),
              const SizedBox(height: 10),
              _PayrollEditOption(
                title: 'Employee tax deduct',
                subtitle: 'Professional tax, fixed monthly amount.',
                value: provider.employeeTaxEnabled,
                controller: provider.employeeTaxAmountController,
                fieldLabel: 'Monthly tax',
                hint: '200',
                onChanged: provider.setEmployeeTax,
              ),
              const SizedBox(height: 10),
              _PayrollEditOption(
                title: 'Overtime add',
                subtitle: 'HR sets hours on the Earnings page. Rate × hours.',
                value: provider.overtimeEnabled,
                controller: provider.overtimeRateController,
                fieldLabel: 'Rate per hour',
                hint: '150',
                onChanged: provider.setOvertime,
              ),
              const SizedBox(height: 10),
              _PayrollEditOption(
                title: 'Bonus add',
                subtitle: 'Fixed monthly bonus added to net pay.',
                value: provider.bonusEnabled,
                controller: provider.bonusAmountController,
                fieldLabel: 'Monthly bonus',
                hint: '2000',
                onChanged: provider.setBonus,
              ),
              const SizedBox(height: 18),

              AppDialogActions(
                primaryLabel: 'Save',
                busy: provider.isLoading,
                onPrimary: _savePayroll,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: _text(14, font: FontFamily.poppinsBold)),
  );

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required String? Function(String?) validator,
    bool isNumber = false,
  }) {
    return CommonTextField(
      controller: controller,
      hintText: hint,
      fontSize: 15,
      borderRadius: 13,
      textInputType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: isNumber
          ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))]
          : null,
      validator: validator,
    );
  }

  Widget _dropdown({
    required String? value,
    required Map<String, String> items,
    required ValueChanged<String> onChanged,
    String? hint,
  }) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFEFE),
        border: Border.all(color: const Color(0xFFDCE5E4)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: hint == null ? null : Text(hint),
          style: _text(14),
          items: [
            for (final item in items.entries)
              DropdownMenuItem(value: item.key, child: Text(item.value)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  Future<void> _savePayroll() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<EmployeeProvider>();
    final employeeId = widget.employee.id;

    if (employeeId == null || employeeId.isEmpty) {
      Fluttertoast.showToast(msg: 'Employee ID not found');
      return;
    }

    final success = await provider.updateEmployee(employeeId);

    if (!mounted) return;
    if (success) Navigator.pop(context);

    Fluttertoast.showToast(
      msg: success
          ? 'Payroll updated successfully'
          : provider.errorMessage ?? 'Failed to update payroll',
      gravity: ToastGravity.BOTTOM,
      backgroundColor: success ? AppColors.appColor : Colors.red,
      textColor: Colors.white,
    );
  }
}

class CreateDepartmentDialog extends StatefulWidget {
  const CreateDepartmentDialog({super.key});

  @override
  State<CreateDepartmentDialog> createState() => _CreateDepartmentDialogState();
}
class _CreateDepartmentDialogState extends State<CreateDepartmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final provider = context.read<EmployeeProvider>();
    setState(() => _saving = true);

    final success = await provider.createDepartment(
      _nameController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _saving = false);
    if (success) Navigator.pop(context);

    Fluttertoast.showToast(
      msg: success
          ? 'Department created successfully'
          : provider.errorMessage ?? 'Failed to create department',
      gravity: ToastGravity.BOTTOM,
      backgroundColor: success ? AppColors.appColor : Colors.red,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'New department',
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppDialogLabel('Name'),
              const SizedBox(height: 4),
              CommonTextField(
                controller: _nameController,
                hintText: 'Enter department name',
                fontSize: 15,
                borderRadius: 13,
                textInputType: TextInputType.text,
                textInputAction: TextInputAction.done,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Department name is required.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              AppDialogActions(
                primaryLabel: 'Save',
                busy: _saving,
                onPrimary: _create,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmployeeDirectoryTab extends StatefulWidget {
  const EmployeeDirectoryTab({super.key});

  @override
  State<EmployeeDirectoryTab> createState() => _EmployeeDirectoryTabState();
}
class _EmployeeDirectoryTabState extends State<EmployeeDirectoryTab>
    with AutomaticKeepAliveClientMixin {
  final _searchController = TextEditingController();
  String _query = '';
  String? _departmentId; // null = all departments

  // Keeps search and filter when you switch tabs
  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matches(Employee e, String? departmentId) {
    if (departmentId != null && e.departmentId != departmentId) return false;

    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;

    return [e.user?.name, e.user?.email, e.employeeCode, e.mobile]
        .any((value) => (value ?? '').toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final provider = context.watch<EmployeeProvider>();
    final departments = (provider.departmentResponse?.data ?? [])
        .where((d) => d.id != null && d.name != null)
        .toList();

    // Fall back to "All" if the selected department no longer exists
    final selected =
    departments.any((d) => d.id == _departmentId) ? _departmentId : null;

    final employees = (provider.employeeResponse?.data ?? [])
        .where((e) => _matches(e, selected))
        .toList();

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Row(
                spacing: 5,
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v),
                        textAlignVertical: TextAlignVertical.center,
                        style: _text(13),
                        decoration: InputDecoration(
                          hintText: 'Search name, email, code',
                          hintStyle: _text(12, color: AppColors.textGrey),
                          contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                          filled: true,
                          fillColor: Colors.white,
                          enabledBorder: _border(const Color(0xFFE5ECEA)),
                          focusedBorder: _border(AppColors.appColor),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 135,
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5ECEA)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: selected,borderRadius: BorderRadius.circular(15),
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        style: _text(12),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All departments',
                                overflow: TextOverflow.ellipsis),
                          ),
                          for (final d in departments)
                            DropdownMenuItem<String?>(
                              value: d.id,
                              child: Text(d.name!,
                                  overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (v) => setState(() => _departmentId = v),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.appColor,
                onRefresh: provider.getEmployees,
                child: employees.isEmpty
                    ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (!provider.isLoading)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: Text('No employees found')),
                      ),
                  ],
                )
                    : GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  itemCount: employees.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    // 2 on phones, more on wider screens
                    crossAxisCount:
                    (MediaQuery.sizeOf(context).width ~/ 220).clamp(2, 6).toInt(),
                    mainAxisExtent: MediaQuery.textScalerOf(context).scale(270),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (_, i) => _DirectoryCard(employee: employees[i]),
                ),
              ),
            ),
          ],
        ),
        if (provider.isLoading) const AppLoaderOverlay(),
      ],
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color),
  );
}

TextStyle _text(
    double size, {
      String font = FontFamily.poppinsRegular,
      Color color = AppColors.textDark,
    }) =>
    TextStyle(fontFamily: font, fontSize: size, color: color);

class _DirectoryCard extends StatelessWidget {
  const _DirectoryCard({required this.employee});

  final Employee employee;


  String get _initials {
    final parts = (employee.user?.name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0]).join().toUpperCase();
  }

  String get _joinDate {
    final d = employee.joinDate;
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final name = employee.user?.name ?? '-';
    final colorIndex =
        name.codeUnits.fold<int>(0, (sum, c) => sum + c) %
            AppColors.avatarPalette.length;

    final (background, foreground) =
    AppColors.avatarPalette[colorIndex];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B6B63).withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              employee.employeeCode ?? '-',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _text(10, color: AppColors.textGrey),
            ),
          ),
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _initials,
              style: _text(17,
                  font: FontFamily.poppinsBold, color: foreground),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(14, font: FontFamily.poppinsBold),
          ),
          Text(
            employee.designation ?? '-',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(11, color: AppColors.textGrey),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F7F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _info(Icons.calendar_today_outlined, _joinDate),
                _info(Icons.apartment_outlined, employee.department?.name),
                _info(Icons.location_on_outlined, employee.branchName),
                _info(Icons.email_outlined, employee.user?.email),
                _info(Icons.phone_outlined, employee.mobile),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 13, color: AppColors.textGrey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value == null || value.isEmpty ? '-' : value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _text(11),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabRefresher extends StatefulWidget {
  const _TabRefresher({required this.child});

  final Widget child;

  @override
  State<_TabRefresher> createState() => _TabRefresherState();
}
class _TabRefresherState extends State<_TabRefresher> {
  TabController? _controller;
  int _lastIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DefaultTabController.of(context);
    if (controller != _controller) {
      _controller?.removeListener(_onTabChanged);
      _controller = controller..addListener(_onTabChanged);
      _lastIndex = controller.index;
    }
  }

  void _onTabChanged() {
    final index = _controller!.index;
    if (index == _lastIndex) return; // avoids calling twice
    _lastIndex = index;

    final provider = context.read<EmployeeProvider>();
    if (index != 2) provider.getEmployees(); // Employees and Directory
    if (index != 0) provider.getDepartment(); // Directory and Departments
  }

  @override
  void dispose() {
    _controller?.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
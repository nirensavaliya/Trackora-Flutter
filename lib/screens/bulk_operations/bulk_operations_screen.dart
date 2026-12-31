
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/core/widgets/common_textfild.dart';
import 'package:trackora/data/models/employee_model.dart';
import 'package:trackora/data/models/bulk_update_model.dart';

import '../../core/widgets/app_loader.dart';
import 'provider/bulk_operations_provider.dart';

class BulkOperationsScreen extends StatefulWidget {
  const BulkOperationsScreen({super.key});

  @override
  State<BulkOperationsScreen> createState() =>
      _BulkOperationsScreenState();
}

class _BulkOperationsScreenState extends State<BulkOperationsScreen> {
  late final TextEditingController _searchController;

  static const Color _border = Color(0xFFE5ECEA);
  static const Color _surface = Colors.white;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Bulk Operations',
        showAction: false,
        onTap: () {},
      ),
      body: Consumer<BulkOperationsProvider>(
        builder: (context, provider, child) {
          final showLoader = provider.isLoading ||
              provider.isSubmitting;

          return Stack(
            children: [
              Column(
                children: [
                  _buildToolbar(context, provider),
                  const Divider(height: 1, color: _border),
                  Expanded(
                    child: _buildEmployeeCards(provider),
                  ),
                ],
              ),

              if (showLoader)
                const Positioned.fill(
                  child: AppLoaderOverlay(),
                ),
            ],
          );
        },
      ),
    );
  }

  // Compact toolbar
  Widget _buildToolbar(
      BuildContext context,
      BulkOperationsProvider provider,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: _surface,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final isWide = constraints.maxWidth > 520;

          return Wrap(
            spacing: 9,
            runSpacing: 9,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: isWide
                    ? 220
                    : constraints.maxWidth,
                child: CommonTextField(
                  controller: _searchController,
                  hintText: 'Search employees...',
                  prefix: const Icon(
                    Icons.search_rounded,
                    size: 17,
                    color: AppColors.textGrey,
                  ),
                  fontSize: 12,
                  borderRadius: 9,
                  onChanged: provider.searchEmployees,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F7F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 15,
                      color: AppColors.appColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${provider.selectedCount} selected',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 11,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                enabled: provider.selectedCount > 0,
                tooltip: 'Assign selected employees',
                onSelected: (value) =>
                    _showAssignDialog(value, provider),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'Reporting Manager',
                    child: Text('Assign reporting manager'),
                  ),
                  PopupMenuItem(
                    value: 'Department',
                    child: Text('Assign department'),
                  ),
                  PopupMenuItem(
                    value: 'Designation',
                    child: Text('Assign designation'),
                  ),
                  PopupMenuItem(
                    value: 'Grade',
                    child: Text('Assign grade'),
                  ),
                  PopupMenuItem(
                    value: 'Location',
                    child: Text('Assign location'),
                  ),
                  PopupMenuItem(
                    value: 'Business Unit',
                    child: Text('Assign business unit'),
                  ),
                  PopupMenuItem(
                    value: 'Worker Type',
                    child: Text('Assign worker type'),
                  ),
                ],
                child: Container(
                  height: 37,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: provider.selectedCount > 0
                        ? AppColors.appColor
                        : AppColors.textGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Assign',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(width: 3),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Assignment dialog
  Future<void> _showAssignDialog(
      String type,
      BulkOperationsProvider provider,
      ) async {
    final messenger = ScaffoldMessenger.of(context);

    provider.loadAssignmentOptions(type);

    final result = await showDialog<BulkUpdateResponse>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BulkAssignDialog(
        provider: provider,
        type: type,
      ),
    );

    if (result == null) return;

    if (result.done > 0) {
      provider.loadEmployees(silent: true);
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${result.done} updated, ${result.failed} failed',
        ),
      ),
    );

    final failures = result.results.where((r) => !r.ok).toList();

    if (failures.isEmpty || !mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${result.failed} not updated'),
        content: SizedBox(
          width: 400,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: failures.length,
            itemBuilder: (_, i) {
              final f = failures[i];

              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  f.name.isEmpty ? f.employeeId : f.name,
                  style: const TextStyle(fontSize: 12),
                ),
                subtitle: Text(
                  f.message,
                  style: const TextStyle(fontSize: 11),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Employee list
  Widget _buildEmployeeCards(BulkOperationsProvider provider) {

    if (provider.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: Colors.red,
              ),
              const SizedBox(height: 8),
              Text(
                provider.error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => provider.loadEmployees(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final employees = provider.filteredEmployees;

    if (employees.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.people_outline_rounded,
              size: 40,
              color: AppColors.textGrey,
            ),
            const SizedBox(height: 8),
            Text(
              provider.searchQuery.isEmpty
                  ? 'No employees found'
                  : 'No matching employees found',
              style: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 12,
                color: AppColors.textGrey,
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
      children: [
        _buildSelectAll(provider, employees.length),
        const SizedBox(height: 9),

        ...List.generate(employees.length, (index) {
          final employee = employees[index];
          final id = employee.id;

          if (id == null || id.isEmpty) {
            return const SizedBox.shrink();
          }

          return _buildEmployeeCard(
            employee: employee,
            index: index,
            selected: provider.selectedIds.contains(id),
            onSelectionChanged: (value) {
              provider.toggleEmployee(id, value);
            },
          );
        }),
      ],
    );
  }

  // Select all
  Widget _buildSelectAll(
      BulkOperationsProvider provider,
      int employeeCount,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Transform.scale(
            scale: 0.88,
            child: Checkbox(
              value: provider.isAllSelected,
              tristate: true,
              activeColor: AppColors.appColor,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              onChanged: (_) => provider.toggleSelectAll(),
            ),
          ),
          const SizedBox(width: 5),
          const Expanded(
            child: Text(
              'Select All Employees',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 11,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            '$employeeCount employees',
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 10,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }


  // Employee card
  Widget _buildEmployeeCard({
    required Employee employee,
    required int index,
    required bool selected,
    required ValueChanged<bool> onSelectionChanged,
  }) {
    final name = employee.user?.name ?? 'Unknown Employee';

    final initials = name.trim().isEmpty
        ? 'U'
        : name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    final avatarColors = AppColors.avatarPalette[
    (name.hashCode & 0x7fffffff) %
        AppColors.avatarPalette.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.appColor.withValues(alpha: 0.035)
            : Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: selected
              ? AppColors.appColor.withValues(alpha: 0.45)
              : const Color(0xFFE5ECEA),
        ),
      ),
      child: Column(
        children: [
          // Employee header
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 7,
            ),
            child: Row(
              children: [
                Transform.scale(
                  scale: 0.86,
                  child: Checkbox(
                    value: selected,
                    activeColor: AppColors.appColor,
                    materialTapTargetSize:
                    MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    onChanged: (value) {
                      onSelectionChanged(value ?? false);
                    },
                  ),
                ),
                CircleAvatar(
                  radius: 17,
                  backgroundColor: avatarColors.$1,
                  child: Text(
                    initials,
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      color: avatarColors.$2,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 11,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        employee.employeeCode?.isNotEmpty == true
                            ? employee.employeeCode!
                            : 'No employee code',
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 9,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.appColor.withValues(alpha: 0.09)
                        : const Color(0xFFF2F7F6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'S.No${index + 1}',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      fontSize: 9,
                      color: selected
                          ? AppColors.appColor
                          : AppColors.textGrey,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(
            height: 1,
            color: Color(0xFFE5ECEA),
          ),

          // Employee details - label left, value right
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount =
                constraints.maxWidth > 650
                    ? 3
                    : constraints.maxWidth > 400
                    ? 2
                    : 1;

                final details = [
                  _EmployeeDetail(
                    label: 'Punch Code',
                    value: employee.punchCode,
                  ),
                  _EmployeeDetail(
                    label: 'Department',
                    value: employee.department?.name,
                  ),
                  _EmployeeDetail(
                    label: 'Sub Department',
                    value: employee.subDepartmentName,
                  ),
                  _EmployeeDetail(
                    label: 'Designation',
                    value: employee.designation,
                  ),
                  _EmployeeDetail(
                    label: 'Worker Type',
                    value: employee.workerTypeName,
                  ),
                  _EmployeeDetail(
                    label: 'Reporting Manager',
                    value: employee.reportingManager,
                  ),
                ];

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: details.length,
                  gridDelegate:
                  SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 5,
                    mainAxisExtent: 25,
                  ),
                  itemBuilder: (context, index) {
                    final detail = details[index];

                    return _buildDetailItem(
                      label: detail.label,
                      value: detail.value,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Compact label-value detail row
  Widget _buildDetailItem({
    required String label,
    required String? value,
  }) {
    final displayValue = value?.trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsMedium,
              fontSize: 10,
              height: 1.3,
              letterSpacing: 0.1,
              color: Color(0xFF84918E),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 5,
          child: Text(
            displayValue == null || displayValue.isEmpty
                ? '–'
                : displayValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 10.5,
              height: 1.3,
              letterSpacing: 0.05,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

// Employee detail model
class _EmployeeDetail {
  final String label;
  final String? value;

  const _EmployeeDetail({
    required this.label,
    required this.value,
  });
}


// Bulk assignment dialog
class _BulkAssignDialog extends StatefulWidget {
  final BulkOperationsProvider provider;
  final String type;

  const _BulkAssignDialog({
    required this.provider,
    required this.type,
  });

  @override
  State<_BulkAssignDialog> createState() =>
      _BulkAssignDialogState();
}

class _BulkAssignDialogState extends State<_BulkAssignDialog> {
  static const Color _border = Color(0xFFE5ECEA);

  String? _value;
  String? _error;

  Future<void> _submit() async {
    setState(() => _error = null);

    try {
      final result = await widget.provider.bulkAssign(
        assignmentType: widget.type,
        valueId: _value!,
      );

      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Widget _options() {
    final p = widget.provider;

    if (p.isLoadingOptions) {
      return const SizedBox(
        height: 90,
        child: Center(
          child: AppLoader(size: 55),
        ),
      );
    }

    if (p.optionsError != null) {
      return TextButton.icon(
        onPressed: () => p.loadAssignmentOptions(widget.type),
        icon: const Icon(Icons.refresh_rounded, size: 17),
        label: Text('${p.optionsError} - Retry'),
      );
    }

    if (p.assignmentOptions.isEmpty) {
      return const Text(
        'No options available.',
        style: TextStyle(fontSize: 12),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: _value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: widget.type,
        labelStyle: const TextStyle(fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(
            color: AppColors.appColor,
          ),
        ),
      ),
      items: p.assignmentOptions
          .map(
            (o) => DropdownMenuItem(
          value: o.id,
          child: Text(
            o.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      )
          .toList(),
      onChanged: p.isSubmitting
          ? null
          : (v) => setState(() => _value = v),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.provider,
      builder: (context, _) {
        final busy = widget.provider.isSubmitting;

        return PopScope(
          canPop: !busy,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            titlePadding: const EdgeInsets.fromLTRB(18, 17, 18, 5),
            contentPadding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
            actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            title: Text(
              'Assign ${widget.type}',
              style: const TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 15,
                color: AppColors.textDark,
              ),
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F7F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.people_outline_rounded,
                            size: 17,
                            color: AppColors.appColor,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            '${widget.provider.selectedCount} employees selected',
                            style: const TextStyle(
                              fontFamily: FontFamily.poppinsMedium,
                              fontSize: 11,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 13),
                    _options(),
                    if (_error != null) ...[
                      const SizedBox(height: 9),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pop(context),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: busy || _value == null
                    ? null
                    : _submit,
                child: busy
                    ? const AppLoader(
                  size: 22,
                  color: Colors.white,
                  rippleCount: 2,
                )
                    : const Text(
                  'Assign',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

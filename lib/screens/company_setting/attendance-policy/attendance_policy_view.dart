import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/attendance_policy_assign_dialog.dart';
import '../../../core/widgets/attendance_policy_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/attendance_policy_model.dart';
import '../providers/attendanc_policy_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class AttendancePolicyView extends StatefulWidget {
  const AttendancePolicyView({super.key});

  @override
  State<AttendancePolicyView> createState() => _AttendancePolicyViewState();
}

class _AttendancePolicyViewState extends State<AttendancePolicyView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AttendancePolicyProvider>()
        ..search('')
        ..load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm([AttendancePolicy? policy]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<AttendancePolicyProvider>()..initForm(policy);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AttendancePolicyFormDialog(
        provider: provider,
        isEdit: policy != null,
      ),
    );
    if (saved == true) {
      _toast(policy == null ? 'Policy added' : 'Policy updated');
    }
  }

  Future<void> _openAssign() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<AttendancePolicyProvider>();
    final policies = provider.items;
    if (policies.isEmpty) {
      _toast('No policy to assign', isError: true);
      return;
    }

    final policy = policies.length == 1
        ? policies.first
        : await showDialog<AttendancePolicy>(
            context: context,
            builder: (_) => _PickPolicyDialog(policies: policies),
          );
    if (policy == null || !mounted) return;

    final assigned = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          AttendancePolicyAssignDialog(provider: provider, policy: policy),
    );
    if (assigned == true && mounted) _toast('Policy assigned');
  }

  Future<void> _confirmDelete(AttendancePolicy policy) async {
    final provider = context.read<AttendancePolicyProvider>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete policy?',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 17,
            color: Color(0xFF1F2A30),
          ),
        ),
        content: Text(
          '"${policy.name}" will be deleted.',
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 14,
            color: Color(0xFF1F2A30),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                color: AppColors.textGrey,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
    if (yes != true) return;

    final error = await provider.delete(policy);
    _toast(error ?? 'Policy deleted', isError: error != null);
  }

  void _toast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      backgroundColor: isError ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendancePolicyProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(
        title: 'Attendance Policy',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New policy',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 14),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: provider.search,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsMedium,
                          fontSize: 14,
                          color: Color(0xFF1F2A30),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search policies',
                          hintStyle: const TextStyle(
                            fontFamily: FontFamily.poppinsRegular,
                            fontSize: 14,
                            color: AppColors.textGrey,
                          ),
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          enabledBorder: _border(
                            AppColors.textGrey.withValues(alpha: 0.20),
                          ),
                          focusedBorder: _border(AppColors.appColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: provider.isLoading ? null : _openAssign,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.appColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Assign',
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsSemiBold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Text(
                  "An employee's own policy wins, then their branch's policy, "
                  'then the default policy.',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.appColor,
                  onRefresh: provider.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 90),
                    children: [
                      if (provider.error != null) ...[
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
                      ] else if (items.isEmpty && !provider.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(top: 60),
                          child: Text(
                            'No policies found',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsMedium,
                              fontSize: 14,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ),
                      for (final policy in items)
                        _PolicyCard(
                          policy: policy,
                          onEdit: () => _openForm(policy),
                          onDelete: policy.isDefault
                              ? null
                              : () => _confirmDelete(policy),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({
    required this.policy,
    required this.onEdit,
    this.onDelete,
  });

  final AttendancePolicy policy;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      policy.name,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 15,
                        color: Color(0xFF1F2A30),
                      ),
                    ),
                    if (policy.isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.appColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Default',
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsSemiBold,
                            fontSize: 11,
                            color: AppColors.appColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.appColor,
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete',
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                  ),
                ),
            ],
          ),
          _info('Late marks', policy.lateText),
          _info('Missed punch', policy.missedPunchAs.label),
          _info('Overtime', policy.overtimeText),
          _info('Other', policy.otherText),
          _info('Branches', '${policy.branchCount}'),
          _info('Employees', '${policy.employeeCount}'),
        ],
      ),
    );
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 6, right: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 12,
              color: Color(0xFF1F2A30),
            ),
          ),
        ),
      ],
    ),
  );
}

class _PickPolicyDialog extends StatelessWidget {
  const _PickPolicyDialog({required this.policies});

  final List<AttendancePolicy> policies;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Assign policy',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 18,
                        color: AppColors.appColor,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 22),
                    color: AppColors.textGrey,
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.only(right: 10, bottom: 8),
                child: Text(
                  'Choose the policy to assign',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 13,
                    color: AppColors.textGrey,
                  ),
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: policies.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final policy = policies[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.only(right: 10),
                      title: Text(
                        policy.name,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 14,
                          color: Color(0xFF1F2A30),
                        ),
                      ),
                      subtitle: policy.isDefault
                          ? const Text(
                              'Default',
                              style: TextStyle(
                                fontFamily: FontFamily.poppinsRegular,
                                fontSize: 12,
                                color: AppColors.appColor,
                              ),
                            )
                          : null,
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textGrey,
                      ),
                      onTap: () => Navigator.pop(context, policy),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

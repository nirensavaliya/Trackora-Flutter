import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/leave_policy_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/leave_type_setting_model.dart';
import '../providers/leave_policy_provider.dart';

class LeavePolicyView extends StatefulWidget {
  const LeavePolicyView({super.key});

  @override
  State<LeavePolicyView> createState() => _LeavePolicyViewState();
}

class _LeavePolicyViewState extends State<LeavePolicyView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<LeavePolicyProvider>()
        ..search('')
        ..setFilter(LeaveStatusFilter.all)
        ..load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm([LeaveTypeSetting? type]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<LeavePolicyProvider>()..initForm(type);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => LeaveTypeFormDialog(
        provider: provider,
        isEdit: type != null,
      ),
    );
    if (saved == true) {
      Fluttertoast.showToast(
        msg: type == null ? 'Leave type added' : 'Leave type updated',
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
    }
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color),
      );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LeavePolicyProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(
        title: 'Leave Policies',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New leave type',
          style: TextStyle(fontFamily: 'Inter_SemiBold', fontSize: 14),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: provider.search,
                  style: const TextStyle(
                    fontFamily: 'Inter_Medium',
                    fontSize: 14,
                    color: Color(0xFF1F2A30),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search leave types',
                    hintStyle: const TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 14,
                      color: AppColors.textGrey,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: _border(
                      AppColors.textGrey.withValues(alpha: 0.20),
                    ),
                    focusedBorder: _border(AppColors.appColor),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 0, 15, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.textGrey.withValues(alpha: 0.20),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<LeaveStatusFilter>(
                      value: provider.filter,
                      isExpanded: true,
                      dropdownColor: Colors.white,
                      style: const TextStyle(
                        fontFamily: 'Inter_Medium',
                        fontSize: 14,
                        color: Color(0xFF1F2A30),
                      ),
                      items: [
                        for (final f in LeaveStatusFilter.values)
                          DropdownMenuItem(
                            value: f,
                            child: Text(f.label),
                          ),
                      ],
                      onChanged: (f) {
                        if (f != null) provider.setFilter(f);
                      },
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Text(
                  'Accrual, sandwich, carry-forward and encashment live on the '
                  'leave type. Balances are the sum of the ledger.',
                  style: TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 11,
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
                            fontFamily: 'Inter_Medium',
                            fontSize: 13,
                            color: AppColors.danger,
                          ),
                        ),
                        TextButton(
                          onPressed: provider.load,
                          child: const Text(
                            'Retry',
                            style: TextStyle(
                              fontFamily: 'Inter_SemiBold',
                              color: AppColors.appColor,
                            ),
                          ),
                        ),
                      ] else if (items.isEmpty && !provider.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(top: 60),
                          child: Text(
                            'No leave types found',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter_Medium',
                              fontSize: 14,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ),
                      for (final type in items)
                        _LeaveTypeCard(
                          type: type,
                          onEdit: () => _openForm(type),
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

class _LeaveTypeCard extends StatelessWidget {
  const _LeaveTypeCard({required this.type, required this.onEdit});

  final LeaveTypeSetting type;
  final VoidCallback onEdit;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${type.code} — ${type.name}',
                  style: const TextStyle(
                    fontFamily: 'Inter_Bold',
                    fontSize: 15,
                    color: Color(0xFF1F2A30),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: Icon(Icons.edit_outlined, color: AppColors.appColor),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              _badge(
                type.isActive ? 'Active' : 'Inactive',
                type.isActive ? AppColors.appColor : AppColors.danger,
              ),
              if (!type.isPaid) _badge('Unpaid', AppColors.danger),
            ],
          ),
          const SizedBox(height: 8),
          _info('Accrual', type.accrualText),
          _info('Quota', '${type.annualQuota}'),
          _info('Year end', type.yearEndText),
          _info('Rules', type.rulesText),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Inter_SemiBold',
            fontSize: 11,
            color: color,
          ),
        ),
      );

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 6, right: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 80,
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Inter_Regular',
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
                  fontFamily: 'Inter_SemiBold',
                  fontSize: 12,
                  color: Color(0xFF1F2A30),
                ),
              ),
            ),
          ],
        ),
      );
}

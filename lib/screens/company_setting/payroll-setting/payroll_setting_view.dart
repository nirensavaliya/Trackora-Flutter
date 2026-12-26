import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/payroll_component_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/payroll_componet_model.dart';
import '../providers/payroll_setting_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class PayrollSettingView extends StatefulWidget {
  const PayrollSettingView({super.key});

  @override
  State<PayrollSettingView> createState() => _PayrollSettingViewState();
}

class _PayrollSettingViewState extends State<PayrollSettingView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SalaryComponentProvider>().load();
    });
  }

  bool _onScroll(ScrollNotification notification) {
    final provider = context.read<SalaryComponentProvider>();
    // end se 300px pehle agla page mangwa lo; error par sirf Retry se
    if (notification.metrics.extentAfter < 300 &&
        provider.loadMoreError == null) {
      provider.loadMore();
    }
    return false;
  }

  Future<void> _openForm([PayRollComponentModel? component]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<SalaryComponentProvider>()
      ..initForm(component);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          PayrollComponentDialog(provider: provider, isEdit: component != null),
    );
    if (saved == true) {
      _toast(component == null ? 'Component added' : 'Component updated');
    }
  }

  void _toast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      backgroundColor: isError ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SalaryComponentProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(
        title: 'Payroll',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add component',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 14),
        ),
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.appColor,
            onRefresh: provider.load,
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                // neeche jagah taaki button last card ko na dhake
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 100),
                children: [
                  if (provider.error != null) ...[
                    const SizedBox(height: 30),
                    Text(
                      provider.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 13,
                        color: AppColors.danger,
                      ),
                    ),
                    _retry(provider.load),
                  ] else if (items.isEmpty && !provider.isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Text(
                        'No payroll components found',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsMedium,
                          fontSize: 14,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ),
                  for (final component in items)
                    _ComponentCard(
                      component: component,
                      onEdit: () => _openForm(component),
                    ),
                  if (provider.isLoadingMore)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.appColor,
                        ),
                      ),
                    ),
                  if (provider.loadMoreError != null) _retry(provider.loadMore),
                ],
              ),
            ),
          ),
          if (provider.isLoading && items.isEmpty) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _retry(VoidCallback onTap) => Center(
    child: TextButton(
      onPressed: onTap,
      child: const Text(
        'Retry',
        style: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          color: AppColors.appColor,
        ),
      ),
    ),
  );
}

class _ComponentCard extends StatelessWidget {
  const _ComponentCard({required this.component, required this.onEdit});

  final PayRollComponentModel component;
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      component.name,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 15,
                        color: Color(0xFF1F2A30),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      component.code,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: Icon(Icons.edit_outlined, color: AppColors.appColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _info('Type', component.type),
          _info('Calc', component.calc),
          _info('Value', _valueText(component.value)),
          _info('PF', component.partOfPfWage ? 'Yes' : 'No'),
          _info('ESI', component.partOfEsiWage ? 'Yes' : 'No'),
        ],
      ),
    );
  }

  String _valueText(num value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6, right: 6),
    child: Row(
      children: [
        SizedBox(
          width: 56,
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

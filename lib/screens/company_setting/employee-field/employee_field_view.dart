import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/employee_field_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/employee_field_model.dart';
import '../providers/employee_field_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class CustomFieldView extends StatefulWidget {
  const CustomFieldView({super.key});

  @override
  State<CustomFieldView> createState() => _CustomFieldViewState();
}

class _CustomFieldViewState extends State<CustomFieldView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<EmployeeFieldProvider>().load();
    });
  }

  void _toast(String message, [Color? color]) => Fluttertoast.showToast(
    msg: message,
    backgroundColor: color ?? AppColors.appColor,
    textColor: Colors.white,
  );

  Future<void> _openForm([CustomFieldModel? field]) async {
    final provider = context.read<EmployeeFieldProvider>()..initForm(field);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CustomFieldDialog(provider: provider),
    );
    if (saved == true) {
      _toast(field == null ? 'Field added' : 'Field updated');
    }
  }

  Future<void> _delete(CustomFieldModel field) async {
    final provider = context.read<EmployeeFieldProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Delete field?',
          style: TextStyle(fontFamily: FontFamily.poppinsBold, fontSize: 17),
        ),
        content: Text(
          '"${field.label}" will be deleted.',
          style: const TextStyle(
            fontFamily: FontFamily.poppinsMedium,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final message = await provider.delete(field);
    message == null
        ? _toast('Field deleted')
        : _toast(message, AppColors.danger);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmployeeFieldProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Employee fields',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add field',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 14),
        ),
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.appColor,
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 100),
              children: [
                if (provider.error != null) ...[
                  Text(
                    provider.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      color: AppColors.danger,
                    ),
                  ),
                  TextButton(
                    onPressed: provider.load,
                    child: const Text('Retry'),
                  ),
                ] else if (provider.items.isEmpty && !provider.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: Text(
                      'No employee fields found',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ),
                for (final field in provider.items) _card(field),
              ],
            ),
          ),
          if (provider.isSaving ||
              (provider.isLoading && provider.items.isEmpty))
            const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _card(CustomFieldModel f) {
    Widget info(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 6, right: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 12,
              color: Color(0xFF1F2A30),
            ),
          ),
        ],
      ),
    );
    String yesNo(bool v) => v ? 'Yes' : 'No';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 10),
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
                child: Text(
                  f.label,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 15,
                    color: Color(0xFF1F2A30),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () => _openForm(f),
                icon: Icon(Icons.edit_outlined, color: AppColors.appColor),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _delete(f),
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              ),
            ],
          ),
          info('Key', f.key),
          info('Type', f.type),
          info('Required', yesNo(f.required)),
          info('Employee can edit', yesNo(f.editableByEmployee)),
          info('Active', yesNo(f.isActive)),
        ],
      ),
    );
  }
}

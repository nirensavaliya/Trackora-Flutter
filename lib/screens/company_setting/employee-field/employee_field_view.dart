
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
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 17,
          ),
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
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.appColor,
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 30),
              children: [
                // Add Field Button
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: provider.isLoading ? null : () => _openForm(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.appColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Add field',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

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
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 12,
                color: AppColors.textGrey,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 12,
              color: Color(0xFF263238),
            ),
          ),
        ],
      ),
    );

    String yesNo(bool v) => v ? 'Yes' : 'No';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 7, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.textGrey.withValues(alpha: 0.13),
        ),
      ),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Text(
                  f.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 14,
                    color: Color(0xFF1F2A30),
                  ),
                ),
              ),
              Container(
                height: 29,
                margin: const EdgeInsets.only(left: 5),
                child: OutlinedButton(
                  onPressed: () => _openForm(f),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.appColor,
                    side: BorderSide(
                      color: AppColors.appColor.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              SizedBox(
                height: 29,
                child: OutlinedButton(
                  onPressed: () => _delete(f),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(
                      color: AppColors.danger.withValues(alpha: 0.3),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 5),

          Divider(
            height: 1,
            thickness: 0.7,
            color: AppColors.textGrey.withValues(alpha: 0.13),
          ),

          const SizedBox(height: 7),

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

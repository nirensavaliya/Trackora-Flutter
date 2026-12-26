import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/weekly_off_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/weekly_off_model.dart';
import '../providers/weekly_off_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class WeeklyOffView extends StatefulWidget {
  const WeeklyOffView({super.key});

  @override
  State<WeeklyOffView> createState() => _WeeklyOffViewState();
}

class _WeeklyOffViewState extends State<WeeklyOffView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WeeklyOffProvider>().load();
    });
  }

  Future<void> _openForm([WeeklyOffPattern? pattern]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<WeeklyOffProvider>()..initForm(pattern);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          WeeklyOffFormDialog(provider: provider, isEdit: pattern != null),
    );
    if (saved == true) {
      _toast(pattern == null ? 'Pattern added' : 'Pattern updated');
    }
  }

  Future<void> _confirmDelete(WeeklyOffPattern pattern) async {
    final provider = context.read<WeeklyOffProvider>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete pattern?',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 17,
            color: Color(0xFF1F2A30),
          ),
        ),
        content: Text(
          '"${pattern.name}" will be deleted.',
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

    final error = await provider.delete(pattern);
    if (!mounted) return;
    _toast(error ?? 'Pattern deleted', isError: error != null);
  }

  void _toast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isError ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeeklyOffProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(
        title: 'Weekly Offs',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New pattern',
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
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 90),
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
                      'No weekly-off patterns found',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 14,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ),
                for (final pattern in items)
                  _PatternCard(
                    pattern: pattern,
                    onEdit: () => _openForm(pattern),
                    onDelete: pattern.isDefault
                        ? null
                        : () => _confirmDelete(pattern),
                  ),
              ],
            ),
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }
}

class _PatternCard extends StatelessWidget {
  const _PatternCard({
    required this.pattern,
    required this.onEdit,
    this.onDelete,
  });

  final WeeklyOffPattern pattern;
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  pattern.name,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 15,
                    color: Color(0xFF1F2A30),
                  ),
                ),
              ),
              if (pattern.isDefault) ...[
                const SizedBox(width: 8),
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
              const Spacer(),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: Icon(Icons.edit_outlined, color: AppColors.appColor),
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
          _info('Rules', describeRules(pattern.rules)),
          _info('Off days in ${pattern.monthLabel}', pattern.offDates),
          _info('Assigned', '${pattern.assignedCount}'),
        ],
      ),
    );
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 6, right: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 11,
            color: AppColors.textGrey,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            fontSize: 13,
            color: Color(0xFF1F2A30),
          ),
        ),
      ],
    ),
  );
}

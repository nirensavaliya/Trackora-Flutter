import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/letter_template_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/letter_template_mddel.dart';
import '../providers/letter_template_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class LetterTemplateView extends StatefulWidget {
  const LetterTemplateView({super.key});

  @override
  State<LetterTemplateView> createState() => _LetterTemplateViewState();
}

class _LetterTemplateViewState extends State<LetterTemplateView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LetterTemplateProvider>().load();
    });
  }

  Future<void> _openForm([LetterTemplateModel? item]) async {
    final provider = context.read<LetterTemplateProvider>()..initForm(item);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => LetterTemplateDialog(provider: provider),
    );
    if (saved == true) {
      Fluttertoast.showToast(
        msg: item == null ? 'Template added' : 'Template updated',
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LetterTemplateProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Letter templates',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add template',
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
                      'No letter templates found',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ),
                for (final item in provider.items)
                  _TemplateCard(item: item, onEdit: () => _openForm(item)),
              ],
            ),
          ),
          if (provider.isLoading && provider.items.isEmpty)
            const AppLoaderOverlay(),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.item, required this.onEdit});
  final LetterTemplateModel item;
  final VoidCallback onEdit;

  Widget _info(String label, String value, [Color? color]) => Padding(
    padding: const EdgeInsets.only(bottom: 6, right: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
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
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 12,
              color: color ?? const Color(0xFF1F2A30),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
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
                  item.name,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsBold,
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
          _info('Type', item.type),
          _info('Needs acceptance', item.requiresAck ? 'Yes' : 'No'),
          _info(
            'Extra values asked',
            item.extraFields.isEmpty ? '—' : item.extraFields.join(', '),
          ),
          _info(
            'Status',
            item.isActive ? 'Active' : 'Inactive',
            item.isActive ? AppColors.appColor : AppColors.danger,
          ),
        ],
      ),
    );
  }
}

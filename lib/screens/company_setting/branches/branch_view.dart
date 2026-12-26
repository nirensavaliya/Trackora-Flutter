import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/utills/file_download.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/branch_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/branch_model.dart';
import '../providers/branch_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class BranchView extends StatefulWidget {
  const BranchView({super.key});

  @override
  State<BranchView> createState() => _BranchViewState();
}

class _BranchViewState extends State<BranchView> {
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BranchProvider>().load();
    });
  }

  Future<void> _openForm([Branch? branch]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<BranchProvider>()..initForm(branch);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          BranchFormDialog(provider: provider, isEdit: branch != null),
    );
    if (saved == true) {
      _toast(branch == null ? 'Branch added' : 'Branch updated');
    }
  }

  Future<void> _confirmDelete(Branch branch) async {
    if (branch.isDefault) return;
    final provider = context.read<BranchProvider>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete branch?',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 17,
            color: Color(0xFF1F2A30),
          ),
        ),
        content: Text(
          '"${branch.name}" will be deleted.',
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

    final error = await provider.delete(branch);
    if (!mounted) return;
    _toast(error ?? 'Branch deleted', isError: error != null);
  }

  Future<void> _download() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      await downloadApiFile(
        endpoint: ApiConstants.branches,
        queryParams: const {'format': 'xlsx'},
        fileName: 'branches.xlsx',
        expectXlsx: true,
      );
      if (!mounted) return;
      _toast('Branches downloaded');
    } catch (e) {
      if (!mounted) return;
      _toast(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _toast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      backgroundColor: isError ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  bool _onScroll(ScrollNotification notification) {
    final provider = context.read<BranchProvider>();
    if (notification.metrics.extentAfter < 300 &&
        provider.loadMoreError == null) {
      provider.loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BranchProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(
        title: 'Branches',
        showAction: false,
        onTap: () {},
        downloading: _downloading,
        onDownload: _download,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        label: const Text(
          'New branch',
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
                        'No branches found',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsMedium,
                          fontSize: 14,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ),
                  for (final branch in items)
                    _BranchCard(
                      branch: branch,
                      stateName: provider.stateName(branch.state),
                      ptStateName: provider.stateName(branch.ptState),
                      onEdit: () => _openForm(branch),
                      onDelete: branch.isDefault
                          ? null
                          : () => _confirmDelete(branch),
                    ),
                  if (provider.isLoadingMore)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.appColor,
                        ),
                      ),
                    ),
                  if (provider.loadMoreError != null)
                    TextButton(
                      onPressed: provider.loadMore,
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          color: AppColors.appColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (provider.isLoading || _downloading) const AppLoaderOverlay(),
        ],
      ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({
    required this.branch,
    required this.stateName,
    required this.ptStateName,
    required this.onEdit,
    this.onDelete,
  });

  final Branch branch;
  final String stateName;
  final String ptStateName;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final city = branch.city ?? '—';
    final cityState = branch.city == null && branch.state == null
        ? '—'
        : '$city\n$stateName';
    final fence = branch.geoFenceRadiusMeters == null
        ? 'Anywhere'
        : '${branch.geoFenceRadiusMeters} m';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      branch.name,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 15,
                        color: Color(0xFF1F2A30),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (branch.isDefault)
                          _chip('Head office', AppColors.appColor),
                        _chip(branch.code, AppColors.textGrey),
                        _chip(
                          branch.isActive ? 'Active' : 'Inactive',
                          branch.isActive
                              ? AppColors.appColor
                              : AppColors.danger,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _info('City / state', cityState),
          _info('PT state', branch.ptState == null ? '—' : ptStateName),
          _info('Geo-fence', fence),
          _info('People', '${branch.employeeCount}'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.appColor,
                    side: const BorderSide(color: AppColors.appColor),
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      minimumSize: const Size.fromHeight(40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Delete',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: FontFamily.poppinsSemiBold,
        fontSize: 11,
        color: color,
      ),
    ),
  );

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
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

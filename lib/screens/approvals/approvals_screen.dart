import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/approval_model.dart';
import 'package:trackora/screens/approvals/providers/approval_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = context.read<ApprovalProvider>();
    _searchController.text = provider.search;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      provider.load();
      provider.loadCount();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.title,
  }) => TextStyle(
    fontFamily: FontFamily.interFor(weight),
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  void _toast(String message, {bool error = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: error ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  Future<void> _decide(ApprovalItem item, {required bool approve}) async {
    final comment = await showDialog<String>(
      context: context,
      builder: (_) => _ApprovalDecisionDialog(item: item, approve: approve),
    );
    if (comment == null || !mounted) return;

    final error = await context.read<ApprovalProvider>().decide(
      id: item.id,
      approve: approve,
      comment: comment,
    );
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast(approve ? 'Request approved' : 'Request rejected');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApprovalProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Approvals',
        showAction: false,
        onTap: null,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.appColor,
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _filters(provider),
                const SizedBox(height: 16),
                if (items.isEmpty && !provider.isLoading)
                  Padding(
                    padding: const EdgeInsets.only(top: 64),
                    child: Column(
                      children: [
                        Icon(
                          Icons.task_alt_rounded,
                          size: 48,
                          color: AppColors.appColor.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          provider.errorMessage ?? 'No approvals waiting',
                          textAlign: TextAlign.center,
                          style: _text(13, color: AppColors.muted),
                        ),
                        if (provider.errorMessage != null)
                          TextButton(
                            onPressed: provider.load,
                            child: const Text('Retry'),
                          ),
                      ],
                    ),
                  )
                else
                  for (final item in items) ...[
                    _card(item),
                    const SizedBox(height: 14),
                  ],
              ],
            ),
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _filters(ApprovalProvider provider) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 46,
            child: TextField(
              controller: _searchController,
              onChanged: provider.setSearch,
              style: _text(13),
              decoration: InputDecoration(
                hintText: 'Search employee',
                hintStyle: _text(13, color: AppColors.muted),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.muted,
                ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: border,
                enabledBorder: border,
                focusedBorder: border.copyWith(
                  borderSide: const BorderSide(color: AppColors.appColor),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 140,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: provider.module,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
              borderRadius: BorderRadius.circular(12),
              style: _text(12, weight: FontWeight.w700),
              items: [
                for (final filter in ApprovalProvider.filters)
                  DropdownMenuItem(
                    value: filter.$1,
                    child: Text(filter.$2, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value != null) provider.setModule(value);
              },
            ),
          ),
        ),
      ],
    );
  }

  IconData _moduleIcon(String label) {
    final value = label.toLowerCase();
    if (value.contains('regular')) return Icons.more_time_rounded;
    if (value.contains('home')) return Icons.home_work_outlined;
    if (value.contains('leave')) return Icons.event_busy_outlined;
    return Icons.assignment_outlined;
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Widget _card(ApprovalItem item) {
    final busy = context.watch<ApprovalProvider>().actingId == item.id;
    final title = item.title.isEmpty ? item.moduleLabel : item.title;
    final parts = title.split(' · ');
    final heading = parts.first;
    final date = parts.skip(1).join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.appColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _moduleIcon(item.moduleLabel),
                  color: AppColors.appColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(heading, style: _text(14, weight: FontWeight.w800)),
                    if (date.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(date, style: _text(12, color: AppColors.muted)),
                    ],
                    if (heading != item.moduleLabel) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.moduleLabel,
                        style: _text(
                          11,
                          weight: FontWeight.w700,
                          color: AppColors.appColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 12,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.waitingLabel,
                      style: _text(
                        11,
                        weight: FontWeight.w700,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),

          // Employee
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.appColor,
                child: Text(
                  _initials(item.requester.name),
                  style: _text(
                    12,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.requester.name,
                      style: _text(13, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.requester.employeeCode,
                      style: _text(11, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Reason + step
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.reason.isNotEmpty) ...[
                  Text(item.reason, style: _text(12)),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    const Icon(
                      Icons.account_tree_outlined,
                      size: 14,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Step ${item.currentStep} of ${item.totalSteps}  •  ${item.stepLabel}',
                        style: _text(
                          11,
                          weight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(
                      color: AppColors.danger.withValues(alpha: 0.4),
                    ),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed:
                      busy || context.read<ApprovalProvider>().actingId != null
                      ? null
                      : () => _decide(item, approve: false),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(
                    'Reject',
                    style: _text(
                      13,
                      weight: FontWeight.w800,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed:
                      busy || context.read<ApprovalProvider>().actingId != null
                      ? null
                      : () => _decide(item, approve: true),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    'Approve',
                    style: _text(
                      13,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApprovalDecisionDialog extends StatefulWidget {
  const _ApprovalDecisionDialog({required this.item, required this.approve});

  final ApprovalItem item;
  final bool approve;

  @override
  State<_ApprovalDecisionDialog> createState() =>
      _ApprovalDecisionDialogState();
}

class _ApprovalDecisionDialogState extends State<_ApprovalDecisionDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (!widget.approve && text.isEmpty) {
      setState(() => _error = 'Reason is required');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final subtitle = [
      item.requester.name,
      if (item.title.isNotEmpty) item.title else item.moduleLabel,
    ].where((part) => part.trim().isNotEmpty).join(' · ');

    return AppDialogShell(
      title: widget.approve ? 'Approve request' : 'Reject request',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              color: AppColors.textGrey,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          AppDialogLabel(
            widget.approve
                ? 'Comment (optional)'
                : 'Reason (sent to the employee)',
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 4,
            textInputAction: TextInputAction.newline,
            decoration: appDialogFieldDecoration(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(
              _error!,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                color: AppColors.danger,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 18),
          AppDialogActions(
            primaryLabel: widget.approve ? 'Approve' : 'Reject',
            primaryColor: widget.approve
                ? AppColors.appColor
                : AppColors.danger,
            onPrimary: _submit,
          ),
        ],
      ),
    );
  }
}

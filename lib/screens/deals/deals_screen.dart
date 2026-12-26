import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/common_textfild.dart';
import '../../core/widgets/app_loader.dart';
import 'Provider/DealsProvider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<DealsProvider>();

      provider.getDeals();
      provider.getPeople();
      provider.getContact();
    });
  }

  // SAME TOAST STYLE AS LEAD SCREEN
  void _showToast(String message, {required bool success}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: success ? Toast.LENGTH_SHORT : Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: success ? AppColors.appColor : Colors.red,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7F8),
      appBar: WorkforceAppBar(
        title: 'Deals',
        actionLabel: 'New Deal',
        onTap: () => _showCreateDealDialog(context),
      ),
      body: Consumer<DealsProvider>(
        builder: (context, provider, child) {
          final deals = provider.dealsModel?.data ?? [];

          return Stack(
            children: [
              if (provider.errorMessage != null && deals.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 42,
                          color: Color(0xff94A3B8),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          provider.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: FontFamily.poppinsMedium,
                            fontSize: 14,
                            color: Color(0xff64748B),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextButton(
                          onPressed: provider.getDeals,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (deals.isEmpty)
                const Center(
                  child: Text(
                    'No deals found',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      fontSize: 14,
                      color: Color(0xff94A3B8),
                    ),
                  ),
                )
              else
                RefreshIndicator(
                  onRefresh: provider.getDeals,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: deals.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final deal = deals[index];

                      return Container(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xffE8EEEC)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xff202828,
                              ).withValues(alpha: .025),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Title and Stage
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    deal.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: FontFamily.poppinsBold,
                                      fontSize: 14,
                                      color: Color(0xff202828),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.appColor.withValues(
                                      alpha: .10,
                                    ),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Text(
                                    deal.stage.replaceAll('_', ' '),
                                    style: TextStyle(
                                      fontFamily: FontFamily.poppinsMedium,
                                      fontSize: 10,
                                      color: AppColors.appColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 5),

                            // Deal Value and Actions
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppColors.appColor.withValues(
                                      alpha: .09,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    Icons.currency_rupee_rounded,
                                    size: 12,
                                    color: AppColors.appColor,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    deal.value.toString(),
                                    style: const TextStyle(
                                      fontFamily: FontFamily.poppinsBold,
                                      fontSize: 17,
                                      color: Color(0xff202828),
                                    ),
                                  ),
                                ),

                                // Edit Button
                                InkWell(
                                  onTap: () {
                                    _showEditDealDialog(context, deal);
                                  },
                                  borderRadius: BorderRadius.circular(7),
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: AppColors.appColor.withValues(
                                        alpha: .09,
                                      ),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Icon(
                                      Icons.edit_outlined,
                                      size: 16,
                                      color: AppColors.appColor,
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 7),

                                // Delete Button
                                InkWell(
                                  onTap: () {
                                    _showDeleteConfirmation(context, deal.id);
                                  },
                                  borderRadius: BorderRadius.circular(7),
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xffEF4444,
                                      ).withValues(alpha: .08),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 16,
                                      color: Color(0xffEF4444),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Notes
                            if (deal.notes != null &&
                                deal.notes!.trim().isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppColors.appColor.withValues(
                                        alpha: .08,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Icon(
                                      Icons.sticky_note_2_outlined,
                                      size: 12,
                                      color: AppColors.appColor,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      deal.notes!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: FontFamily.poppinsRegular,
                                        fontSize: 12,
                                        height: 1.4,
                                        color: Color(0xff788580),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),

              // FULL SCREEN LOADER
              if (provider.isListLoading) const AppLoaderOverlay(),
            ],
          );
        },
      ),
    );
  }

  // OPEN CREATE DEAL DIALOG
  void _showCreateDealDialog(BuildContext context) {
    final provider = context.read<DealsProvider>();

    provider.resetDealForm();

    _showDealDialog(context);
  }

  // OPEN EDIT DEAL DIALOG
  void _showEditDealDialog(BuildContext context, deal) {
    final provider = context.read<DealsProvider>();

    provider.editDeal(deal);

    _showDealDialog(context);
  }

  // COMMON CREATE / EDIT DIALOG
  void _showDealDialog(BuildContext context) {
    final provider = context.read<DealsProvider>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Consumer<DealsProvider>(
          builder: (context, provider, child) {
            final isEditing = provider.editingDealId != null;

            return AppDialogShell(
              title: isEditing ? 'Edit Deal' : 'New Deal',
              child: Stack(
                children: [
                  SingleChildScrollView(
                    child: Form(
                      key: provider.dealFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _leadSectionHeader(
                            icon: Icons.handshake_outlined,
                            title: 'Deal information',
                            subtitle: 'Enter the basic deal details',
                          ),

                          const SizedBox(height: 14),

                          const AppDialogLabel('Deal Title'),
                          const SizedBox(height: 6),

                          CommonTextField(
                            controller: provider.titleController,
                            hintText: 'Enter deal title',
                            fontSize: 15,
                            borderRadius: 12,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Deal title is required.';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 14),

                          const AppDialogLabel('Deal Value'),
                          const SizedBox(height: 6),

                          CommonTextField(
                            controller: provider.valueController,
                            hintText: 'Enter deal amount',
                            fontSize: 15,
                            borderRadius: 12,
                            textInputType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Deal value is required.';
                              }

                              final amount = double.tryParse(value.trim());

                              if (amount == null) {
                                return 'Please enter a valid deal value.';
                              }

                              if (amount <= 0) {
                                return 'Deal value must be greater than zero.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 14),

                          const AppDialogLabel('Stage'),
                          const SizedBox(height: 6),

                          _LeadDropdown<String>(
                            value: provider.selectedStage,
                            hintText: 'Select stage',
                            items: provider.stageList.map((stage) {
                              return DropdownMenuItem<String>(
                                value: stage,
                                child: Text(
                                  stage.replaceAll('_', ' '),
                                  style: const TextStyle(
                                    fontFamily: FontFamily.poppinsMedium,
                                    fontSize: 14,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: provider.setStage,
                          ),

                          const SizedBox(height: 18),

                          _leadSectionHeader(
                            icon: Icons.contacts_outlined,
                            title: 'Contact & assignment',
                            subtitle: 'Connect a contact and assign this deal',
                          ),

                          const SizedBox(height: 14),

                          const AppDialogLabel('Contact'),
                          const SizedBox(height: 6),

                          _LeadDropdown<String>(
                            value: provider.selectedContactId,
                            hintText: 'Select contact',
                            items: (provider.contactModel?.data ?? []).map((
                              contact,
                            ) {
                              return DropdownMenuItem<String>(
                                value: contact.id.toString(),
                                child: Text(
                                  contact.name.toString(),
                                  style: const TextStyle(
                                    fontFamily: FontFamily.poppinsMedium,
                                    fontSize: 14,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: provider.setContact,
                          ),

                          const SizedBox(height: 14),

                          const AppDialogLabel('Assign To'),
                          const SizedBox(height: 6),

                          _LeadDropdown<String>(
                            value: provider.selectedAssignedId,
                            hintText: 'Select employee',
                            items: (provider.userModel?.data ?? []).map((user) {
                              return DropdownMenuItem<String>(
                                value: user.id.toString(),
                                child: Text(
                                  user.name.toString(),
                                  style: const TextStyle(
                                    fontFamily: FontFamily.poppinsMedium,
                                    fontSize: 14,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: provider.setAssignedUser,
                          ),

                          const SizedBox(height: 18),

                          _leadSectionHeader(
                            icon: Icons.notes_rounded,
                            title: 'Additional information',
                            subtitle: 'Add notes related to this deal',
                          ),

                          const SizedBox(height: 14),

                          const AppDialogLabel('Notes'),
                          const SizedBox(height: 6),

                          CommonTextField(
                            controller: provider.notesController,
                            hintText: 'Enter deal notes',
                            fontSize: 15,
                            borderRadius: 12,
                            maxLine: 3,
                          ),

                          const SizedBox(height: 18),

                          AppDialogActions(
                            primaryLabel: isEditing
                                ? 'Update Deal'
                                : 'Create Deal',
                            onPrimary: () async {
                              if (provider.isLoading) return;

                              // VALIDATE FORM BEFORE API CALL
                              if (!(provider.dealFormKey.currentState
                                      ?.validate() ??
                                  false)) {
                                return;
                              }

                              final wasEditing = provider.editingDealId != null;
                              final dealId = provider.editingDealId;

                              final success = wasEditing
                                  ? await provider.updateDeal(dealId!)
                                  : await provider.createDeal();

                              if (!dialogContext.mounted) return;

                              if (success) {
                                Navigator.pop(dialogContext);

                                _showToast(
                                  wasEditing
                                      ? 'Deal updated successfully'
                                      : 'Deal created successfully',
                                  success: true,
                                );
                              } else {
                                _showToast(
                                  provider.errorMessage ??
                                      (wasEditing
                                          ? 'Unable to update deal'
                                          : 'Unable to create deal'),
                                  success: false,
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (provider.isLoading)
                    const Positioned.fill(child: AppLoaderOverlay()),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // DELETE CONFIRMATION
  void _showDeleteConfirmation(BuildContext context, String dealId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Deal?',
            style: TextStyle(
              fontFamily: FontFamily.poppinsBold,
              fontSize: 17,
              color: Color(0xff202828),
            ),
          ),
          content: const Text(
            'Are you sure you want to delete this deal? This action cannot be undone.',
            style: TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 13,
              height: 1.5,
              color: Color(0xff64748B),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsMedium,
                  color: Color(0xff64748B),
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                final provider = context.read<DealsProvider>();

                if (provider.isLoading) return;

                final success = await provider.deleteDeal(dealId);

                if (!dialogContext.mounted) return;

                Navigator.pop(dialogContext);

                if (success) {
                  _showToast('Deal deleted successfully', success: true);
                } else {
                  _showToast(
                    provider.errorMessage ?? 'Unable to delete deal',
                    success: false,
                  );
                }
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  color: Color(0xffEF4444),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _leadSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: AppColors.appColor.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppColors.appColor, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  color: AppColors.textDark,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  color: AppColors.textGrey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeadDropdown<T> extends StatelessWidget {
  final T? value;
  final String hintText;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _LeadDropdown({
    required this.value,
    required this.hintText,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final validValue = value != null && items.any((item) => item.value == value)
        ? value
        : null;

    return Container(
      height: 49,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xffFBFCFC),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xffDEE7E5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: validValue,
          isExpanded: true,
          hint: Text(
            hintText,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 14,
              color: Color(0xff202828),
            ),
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xff394745),
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

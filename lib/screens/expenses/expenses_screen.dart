import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/screens/expenses/provider/expense_provider.dart';
import 'package:trackora/screens/expenses/receipt_viewer_screen.dart';

import '../../core/storage/local_storage.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_loader.dart';
import '../../core/widgets/common_textfild.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../data/models/expense_category_model.dart';
import '../../data/models/expense_model.dart';

class ExpensesScreen extends StatefulWidget {
  final VoidCallback? onNewClaim;
  final VoidCallback? onExport;
  final ValueChanged<ExpenseModel>? onView;

  const ExpensesScreen({
    super.key,
    this.onNewClaim,
    this.onExport,
    this.onView,
  });

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  int selectedTab = 0;
  String selectedStatus = 'All statuses';

  final List<String> statuses = [
    'All statuses',
    'Pending',
    'Approved',
    'Rejected',
    'Paid',
    'Cancelled',
  ];

  String userType = '';

  bool get isAdmin => userType == 'ADMIN';
  bool get isHr => userType == 'HR';
  bool get isUser => userType == 'USER';

  // Available tabs according to role
  List<String> get availableTabs {
    if (isAdmin) {
      return ['My Claims', 'All Claims', 'Categories'];
    }

    if (isHr) {
      return ['My Claims', 'All Claims'];
    }

    return ['My Claims'];
  }

  Color get _primary => AppColors.appColor;
  Color get _border => AppColors.border;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(fontFamily: FontFamily.poppinsMedium),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  TextStyle _textStyle({
    double size = 13,
    Color? color,
    String? font,
    FontWeight? weight,
  }) {
    return TextStyle(
      fontFamily: font ?? FontFamily.poppinsRegular,
      fontSize: size,
      color: color ?? AppColors.textDark,
      fontWeight: weight,
    );
  }

  Future<void> _cancelClaim(ExpenseModel claim) async {
    final provider = context.read<ExpenseProvider>();

    // Ignore repeat taps while this claim is already cancelling.
    if (provider.cancellingIds.contains(claim.id)) return;

    final success = await provider.cancelClaim(claim.id);
    if (!mounted) return;

    _showMessage(
      success
          ? 'Claim cancelled successfully'
          : provider.claimActionError ?? 'Failed to cancel claim',
    );
  }

  Future<void> _exportClaims() async {
    final message = await context.read<ExpenseProvider>().exportClaims(
      mine: selectedTab == 0,
    );
    if (!mounted || message == null) return;
    _showMessage(message);
  }

  Widget _buildExportButton() {
    final isExporting = context.read<ExpenseProvider>().isExporting;

    return InkWell(
      onTap: isExporting ? null : widget.onExport ?? _exportClaims,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: isExporting
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                'Export Excel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _textStyle(size: 12, font: FontFamily.poppinsSemiBold),
              ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    userType = (GetStorageData.readString(GetStorageData.userType) ?? '')
        .toString()
        .trim()
        .toUpperCase();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Fetch claims
      _loadClaims();
      // Fetch categories for ALL roles.
      // USER and HR need categories for New Claim.
      context.read<ExpenseProvider>().fetchCategories();
    });
  }

  Future<void> _loadClaims() async {
    if (!mounted || (isAdmin && selectedTab == 2)) return;

    await context.read<ExpenseProvider>().fetchClaims(mine: selectedTab == 0);
  }

  List<ExpenseModel> get filteredClaims {
    final provider = context.read<ExpenseProvider>();
    final claims = selectedTab == 0 ? provider.myClaims : provider.allClaims;
    if (selectedStatus == 'All statuses') return claims;
    return claims
        .where(
          (e) =>
              provider.statusOf(e).toLowerCase() ==
              selectedStatus.toLowerCase(),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();

    final isLoading =
        provider.isExporting ||
        (isAdmin && provider.isCategoryLoading) ||
        provider.mine.isLoading ||
        ((isAdmin || isHr) && provider.team.isLoading) ||
        provider.cancellingIds.isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: [
        Scaffold(
          backgroundColor: AppColors.scaffoldBg,
          appBar: WorkforceAppBar(
            title: 'Expenses',
            showAction: false,
            onTap: () {},
          ),
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(15, 16, 15, 25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTabs(),
                  const SizedBox(height: 18),
                  if (isAdmin && selectedTab == 2) ...[
                    _buildCategories(provider),
                  ] else ...[
                    _buildActions(),
                    const SizedBox(height: 12),
                    _buildClaimsSection(provider),
                  ],
                ],
              ),
            ),
          ),
        ),
        // Global loading overlay
        if (isLoading) const Positioned.fill(child: AppLoaderOverlay()),
      ],
    );
  }

  // Tabs
  Widget _buildTabs() {
    final tabs = availableTabs;

    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final selected = selectedTab == index;

          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  selectedTab = index;
                  selectedStatus = 'All statuses';
                });

                _loadClaims();
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? _primary : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  tabs[index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    size: 12,
                    color: selected ? _primary : AppColors.textGrey,
                    font: selected
                        ? FontFamily.poppinsSemiBold
                        : FontFamily.poppinsMedium,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // Actions and filters
  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              border: Border.all(color: _border),
              borderRadius: BorderRadius.circular(11),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedStatus,
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.textGrey,
                ),
                style: _textStyle(size: 12, font: FontFamily.poppinsMedium),
                items: statuses.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedStatus = value);
                  }
                },
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(flex: 4, child: _buildExportButton()),

        if (selectedTab == 0) ...[
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: widget.onNewClaim ?? _showNewClaimDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Text(
                  'New Claim',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _textStyle(
                    size: 12,
                    color: Colors.white,
                    font: FontFamily.poppinsSemiBold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // New Expense Claim Dialog

  void _showNewClaimDialog() {
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    // Get provider from ExpensesScreen context
    final provider = context.read<ExpenseProvider>();

    final activeCategories = provider.categories
        .where((c) => c.isActive)
        .toList();

    if (activeCategories.isEmpty) {
      _showMessage('No active expense categories available');
      amountController.dispose();
      descriptionController.dispose();
      return;
    }

    String selectedCategoryId = activeCategories.first.id;
    DateTime selectedDate = DateTime.now();
    PlatformFile? attachedBill;
    bool isSubmitting = false;

    String formatDate(DateTime date) {
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final category = activeCategories.firstWhere(
              (c) => c.id == selectedCategoryId,
            );

            final billRequired = category.needsReceipt;

            return AppDialogShell(
              title: 'New expense claim',
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category and Date
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppDialogLabel('Category'),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                initialValue: selectedCategoryId,
                                isExpanded: true,
                                decoration: appDialogFieldDecoration(),
                                style: _textStyle(
                                  size: 12,
                                  font: FontFamily.poppinsMedium,
                                ),
                                items: activeCategories.map((c) {
                                  return DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      c.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setDialogState(() {
                                      selectedCategoryId = value;
                                      attachedBill = null;
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppDialogLabel('Date'),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: dialogContext,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now(),
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: ColorScheme.light(
                                            primary: _primary,
                                            onPrimary: Colors.white,
                                            surface: Colors.white,
                                            onSurface: AppColors.textDark,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );

                                  if (picked != null) {
                                    setDialogState(() {
                                      selectedDate = picked;
                                    });
                                  }
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 48,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F8F7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8E6),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          formatDate(selectedDate),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _textStyle(
                                            size: 11,
                                            font: FontFamily.poppinsMedium,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 15,
                                        color: AppColors.textGrey,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Amount
                    const AppDialogLabel('Amount (₹)'),
                    const SizedBox(height: 8),

                    CommonTextField(
                      controller: amountController,
                      hintText: 'Enter amount',
                      fontSize: 13,
                      textInputType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter amount';
                        }
                        final amount = double.tryParse(value.trim());
                        if (amount == null || amount <= 0) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                    // Monthly category limit
                    if (category.monthlyLimit != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Monthly limit for ${category.name}: ${category.limitText}',
                        style: _textStyle(
                          size: 11,
                          color: AppColors.textGrey,
                          font: FontFamily.poppinsMedium,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Description
                    const AppDialogLabel('What was it for?'),
                    const SizedBox(height: 8),

                    CommonTextField(
                      controller: descriptionController,
                      hintText: 'Describe your expense...',
                      fontSize: 13,
                      maxLine: 3,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.newline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter expense description';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Attach Bill
                    const AppDialogLabel('Supporting document'),
                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: () async {
                        if (isSubmitting) return;

                        final file = await FilePicker.pickFile(
                          type: FileType.custom,
                          allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                        );

                        if (file != null && dialogContext.mounted) {
                          setDialogState(() => attachedBill = file);
                        }
                      },
                      icon: Icon(
                        Icons.attach_file_rounded,
                        size: 17,
                        color: _primary,
                      ),
                      label: Text(
                        attachedBill?.name ?? 'Attach bill (photo or PDF)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _textStyle(
                          size: 12,
                          color: _primary,
                          font: FontFamily.poppinsSemiBold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primary,
                        side: BorderSide(color: _border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      billRequired
                          ? 'A bill is required for this category.'
                          : 'Bill attachment is optional.',
                      style: _textStyle(size: 11, color: AppColors.textGrey),
                    ),

                    const SizedBox(height: 22),

                    // Shared Actions
                    AppDialogActions(
                      cancelLabel: 'Cancel',
                      primaryLabel: isSubmitting
                          ? 'Submitting...'
                          : 'Submit claim',
                      onCancel: () {
                        if (!isSubmitting) {
                          Navigator.pop(dialogContext);
                        }
                      },
                      onPrimary: () async {
                        if (isSubmitting || !formKey.currentState!.validate()) {
                          return;
                        }

                        if (billRequired && attachedBill == null) {
                          _showMessage('Please attach the required bill');
                          return;
                        }

                        setDialogState(() => isSubmitting = true);

                        // Use the provider declared outside StatefulBuilder
                        final success = await provider.addClaim(
                          categoryId: selectedCategoryId,
                          date: selectedDate,
                          amount: double.parse(amountController.text.trim()),
                          description: descriptionController.text,
                          bill: attachedBill,
                        );

                        if (!mounted || !dialogContext.mounted) return;

                        if (success) {
                          debugPrint('Expense claim submitted successfully');

                          Navigator.pop(dialogContext);
                          _showMessage('Expense claim submitted successfully');
                        } else {
                          setDialogState(() => isSubmitting = false);

                          debugPrint(
                            'Expense claim error: '
                            '${provider.claimActionError}',
                          );

                          _showMessage(
                            provider.claimActionError ?? 'Failed to add claim',
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      // Wait for the close animation before disposing.
      Future.delayed(const Duration(milliseconds: 400), () {
        amountController.dispose();
        descriptionController.dispose();
      });
    });
  }

  Widget _buildClaimsSection(ExpenseProvider provider) {
    final mine = selectedTab == 0;
    final state = mine ? provider.mine : provider.team;

    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.items.isEmpty) {
      return Center(
        child: TextButton(
          onPressed: _loadClaims,
          child: Text('${state.error}\nTap to retry'),
        ),
      );
    }

    return Column(
      children: [
        if (state.isLoading) const LinearProgressIndicator(),
        if (state.error != null)
          TextButton(
            onPressed: _loadClaims,
            child: Text('${state.error}\nTap to retry'),
          ),
        mine ? _buildClaimsList() : _buildAllClaimsTable(),
        if (state.isLoadingMore)
          const CircularProgressIndicator()
        else if (state.moreError != null)
          TextButton(
            onPressed: () => provider.loadMore(mine: mine),
            child: Text('${state.moreError}\nTap to retry'),
          )
        else if (state.hasMore)
          OutlinedButton(
            onPressed: () => provider.loadMore(mine: mine),
            child: const Text('Load more'),
          ),
      ],
    );
  }

  // All Claims - Combined Card UI
  Widget _buildAllClaimsTable() {
    final claims = filteredClaims;

    if (claims.isEmpty) {
      return _buildEmptyClaims();
    }

    Widget detailRow(IconData icon, String label, String value) {
      return Row(
        children: [
          Icon(icon, size: 15, color: AppColors.textGrey),
          const SizedBox(width: 8),
          SizedBox(
            width: 65,
            child: Text(
              label,
              style: _textStyle(
                size: 11,
                color: AppColors.textGrey,
                font: FontFamily.poppinsMedium,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: _textStyle(
                size: 11,
                color: AppColors.textDark,
                font: FontFamily.poppinsSemiBold,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: claims.map((claim) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border.withValues(alpha: 0.8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          claim.employeeName.isEmpty
                              ? claim.category
                              : claim.employeeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _textStyle(
                            size: 13,
                            font: FontFamily.poppinsSemiBold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 11,
                              color: AppColors.textGrey,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                claim.date,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _textStyle(
                                  size: 10,
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatus(context.read<ExpenseProvider>().statusOf(claim)),
                ],
              ),

              const SizedBox(height: 13),

              // Details Section
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F9F8),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFEAF0EE)),
                ),
                child: Column(
                  children: [
                    detailRow(
                      Icons.category_outlined,
                      'Category',
                      claim.category,
                    ),
                    const SizedBox(height: 11),
                    detailRow(
                      Icons.currency_rupee_rounded,
                      'Amount',
                      '₹${claim.amount.toStringAsFixed(0)}',
                    ),
                    const SizedBox(height: 11),
                    detailRow(
                      Icons.account_balance_wallet_outlined,
                      'Paid Via',
                      claim.paidVia.isEmpty ? '—' : claim.paidVia,
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(
                        height: 1,
                        thickness: 0.7,
                        color: Color(0xFFE5ECE9),
                      ),
                    ),

                    // View Details
                    Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 15,
                          color: AppColors.textGrey,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Expense Details',
                            style: _textStyle(
                              size: 11,
                              color: AppColors.textGrey,
                              font: FontFamily.poppinsMedium,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 30,
                          child: OutlinedButton(
                            onPressed: () {
                              if (widget.onView != null) {
                                widget.onView!(claim);
                              } else {
                                _showClaimDetails(claim);
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _primary,
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: _primary.withValues(alpha: 0.22),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              minimumSize: const Size(58, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              'View',
                              style: _textStyle(
                                size: 10,
                                color: _primary,
                                font: FontFamily.poppinsSemiBold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // Claims List - My Claims
  Widget _buildClaimsList() {
    final claims = filteredClaims;

    if (claims.isEmpty) {
      return _buildEmptyClaims();
    }

    return Column(
      children: claims.map((claim) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildClaimCard(claim),
        );
      }).toList(),
    );
  }

  // Empty Claims
  Widget _buildEmptyClaims() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.receipt_long_outlined, color: _primary, size: 28),
          ),
          const SizedBox(height: 13),
          Text(
            'No expenses found',
            style: _textStyle(size: 14, font: FontFamily.poppinsSemiBold),
          ),
          const SizedBox(height: 6),
          Text(
            'Your expense claims will appear here.',
            textAlign: TextAlign.center,
            style: _textStyle(size: 11, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }

  // Individual Claim Card - My Claims
  Widget _buildClaimCard(ExpenseModel claim) {
    final status = context.read<ExpenseProvider>().statusOf(claim);

    Widget detailRow(IconData icon, String label, String value) {
      return Row(
        children: [
          Icon(icon, size: 15, color: AppColors.textGrey),
          const SizedBox(width: 8),
          SizedBox(
            width: 65,
            child: Text(
              label,
              style: _textStyle(
                size: 11,
                color: AppColors.textGrey,
                font: FontFamily.poppinsMedium,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: _textStyle(
                size: 11,
                color: AppColors.textDark,
                font: FontFamily.poppinsSemiBold,
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _textStyle(
                        size: 13,
                        font: FontFamily.poppinsSemiBold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 11,
                          color: AppColors.textGrey,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            claim.date,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _textStyle(
                              size: 10,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatus(status),
            ],
          ),

          const SizedBox(height: 13),

          // Details section
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9F8),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0xFFEAF0EE)),
            ),
            child: Column(
              children: [
                detailRow(
                  Icons.currency_rupee_rounded,
                  'Amount',
                  '₹${claim.amount.toStringAsFixed(0)}',
                ),
                const SizedBox(height: 11),
                detailRow(
                  Icons.account_balance_wallet_outlined,
                  'Paid Via',
                  claim.paidVia.isEmpty ? '—' : claim.paidVia,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    thickness: 0.7,
                    color: Color(0xFFE5ECE9),
                  ),
                ),

                // View action
                Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 15,
                      color: AppColors.textGrey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Expense Details',
                        style: _textStyle(
                          size: 11,
                          color: AppColors.textGrey,
                          font: FontFamily.poppinsMedium,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 30,
                      child: OutlinedButton(
                        onPressed: () {
                          if (widget.onView != null) {
                            widget.onView!(claim);
                          } else {
                            _showClaimDetails(claim);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _primary,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: _primary.withValues(alpha: 0.22),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          minimumSize: const Size(58, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'View',
                          style: _textStyle(
                            size: 10,
                            color: _primary,
                            font: FontFamily.poppinsSemiBold,
                          ),
                        ),
                      ),
                    ),
                    if (status.toLowerCase() == 'pending') ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 30,
                        child: OutlinedButton(
                          onPressed:
                              context
                                  .read<ExpenseProvider>()
                                  .cancellingIds
                                  .contains(claim.id)
                              ? null
                              : () => _cancelClaim(claim),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _primary,
                            backgroundColor: Colors.white,
                            side: BorderSide(
                              color: _primary.withValues(alpha: 0.22),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            minimumSize: const Size(58, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: _textStyle(
                              size: 10,
                              color: _primary,
                              font: FontFamily.poppinsSemiBold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail(String label, String value, {bool isAmount = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _textStyle(
            size: 9,
            color: AppColors.textGrey,
            font: FontFamily.poppinsMedium,
          ).copyWith(letterSpacing: 0.5),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _textStyle(
            size: isAmount ? 15 : 11,
            font: FontFamily.poppinsSemiBold,
          ),
        ),
      ],
    );
  }

  // View Claim Details
  void _showClaimDetails(ExpenseModel claim) {
    final status = context.read<ExpenseProvider>().statusOf(claim);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AppDialogShell(
          title: 'Expense Claim',
          maxWidth: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category and amount
              Row(
                children: [
                  Expanded(child: _buildDetail('CATEGORY', claim.category)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDetail(
                      'AMOUNT',
                      '₹${claim.amount.toStringAsFixed(2)}',
                      isAmount: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              _buildDetail('DATE', claim.date),
              const SizedBox(height: 14),

              _buildDetail(
                'DESCRIPTION',
                claim.description.trim().isEmpty
                    ? 'No description provided'
                    : claim.description,
              ),
              const SizedBox(height: 14),

              // Status
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'STATUS',
                      style: _textStyle(
                        size: 10,
                        color: AppColors.textGrey,
                        font: FontFamily.poppinsMedium,
                      ),
                    ),
                  ),
                  _buildStatus(status),
                ],
              ),

              const SizedBox(height: 15),
              Divider(color: _border, height: 1),
              const SizedBox(height: 14),

              // Receipts header
              Row(
                children: [
                  Icon(Icons.attach_file_rounded, size: 16, color: _primary),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Receipts',
                      style: _textStyle(
                        size: 12,
                        font: FontFamily.poppinsSemiBold,
                      ),
                    ),
                  ),
                  Text(
                    '${claim.receipts.length} attached',
                    style: _textStyle(size: 10, color: AppColors.textGrey),
                  ),
                ],
              ),
              const SizedBox(height: 9),

              if (claim.receipts.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F9F8),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _border),
                  ),
                  child: Text(
                    'No receipts attached',
                    textAlign: TextAlign.center,
                    style: _textStyle(size: 11, color: AppColors.textGrey),
                  ),
                )
              else
                ...claim.receipts.map((receipt) {
                  final fileName = receipt.name.trim().isNotEmpty
                      ? receipt.name
                      : 'Expense receipt';

                  final isPdf = fileName.toLowerCase().endsWith('.pdf');

                  return InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReceiptViewerScreen(
                          source: receipt.url, // or receipt.url
                          name: fileName,
                        ),
                      ),
                    ),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F9F8),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isPdf
                                ? Icons.picture_as_pdf_rounded
                                : Icons.image_outlined,
                            size: 19,
                            color: isPdf ? const Color(0xFFD94343) : _primary,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _textStyle(
                                size: 11,
                                font: FontFamily.poppinsMedium,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: Color(0xFF16834A),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  // Status Badge
  Widget _buildStatus(String status) {
    final normalized = status.toLowerCase();

    Color foreground;
    Color background;

    switch (normalized) {
      case 'approved':
        foreground = const Color(0xFF16834A);
        background = const Color(0xFFE8F7EE);
        break;
      case 'paid':
        foreground = const Color(0xFF167A69);
        background = const Color(0xFFE4F5F1);
        break;
      case 'rejected':
      case 'cancelled':
        foreground = const Color(0xFFBA3030);
        background = const Color(0xFFFFEEEE);
        break;
      default:
        foreground = const Color(0xFFB7791F);
        background = const Color(0xFFFFF5DF);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        maxLines: 1,
        style: TextStyle(
          fontFamily: FontFamily.poppinsBold,
          fontSize: 9,
          color: foreground,
        ),
      ),
    );
  }

  // Categories
  Widget _buildCategories(ExpenseProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Add Category Button
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            height: 42,
            child: ElevatedButton(
              onPressed: () {
                _showCategoryDialog();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Add Category',
                style: _textStyle(
                  size: 12,
                  color: Colors.white,
                  font: FontFamily.poppinsSemiBold,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Loading (first time only)
        if (provider.isCategoryLoading && provider.categories.isEmpty) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
        ],

        // Error
        if (provider.categoryError != null)
          Center(
            child: TextButton(
              onPressed: provider.fetchCategories,
              child: Text(
                '${provider.categoryError}\nTap to retry',
                textAlign: TextAlign.center,
              ),
            ),
          ),

        // Empty
        if (!provider.isCategoryLoading &&
            provider.categoryError == null &&
            provider.categories.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Text(
                'No categories found',
                style: _textStyle(size: 13, color: AppColors.textGrey),
              ),
            ),
          ),

        // Category Cards
        ...provider.categories.map((category) {
          final isActive = category.isActive;
          final billNeeded = category.needsReceipt;

          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 11),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: _border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.025),
                  blurRadius: 9,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Name and Edit
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CATEGORY',
                            style: _textStyle(
                              size: 9,
                              color: AppColors.textGrey,
                              font: FontFamily.poppinsMedium,
                            ).copyWith(letterSpacing: 0.6),
                          ),
                          Text(
                            category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _textStyle(
                              size: 13,
                              font: FontFamily.poppinsSemiBold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () {
                        _showCategoryDialog(category: category);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primary,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: _primary.withValues(alpha: 0.20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Edit',
                        style: _textStyle(
                          size: 11,
                          color: _primary,
                          font: FontFamily.poppinsSemiBold,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 9),

                Divider(height: 1, thickness: 0.8, color: _border),

                const SizedBox(height: 9),

                // Category Information
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _categoryInfo('MONTHLY LIMIT', category.limitText),
                    ),
                    Expanded(
                      child: _categoryInfo(
                        'BILL NEEDED',
                        billNeeded ? 'Yes' : 'No',
                      ),
                    ),
                    Expanded(
                      child: _categoryInfo(
                        'ACTIVE',
                        isActive ? 'Yes' : 'No',
                        isActive: isActive,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // Add / Edit Category Dialog
  void _showCategoryDialog({ExpenseCategoryModel? category}) {
    final isEdit = category != null;

    final nameController = TextEditingController(text: category?.name ?? '');

    // Convert formatted limit into an editable number.
    final existingLimit =
        category?.limitText.replaceAll(RegExp(r'[^0-9.]'), '') ?? '';

    final limitController = TextEditingController(text: existingLimit);

    final formKey = GlobalKey<FormState>();

    bool billCompulsory = category?.needsReceipt ?? true;
    bool isActive = category?.isActive ?? true;
    bool isSaving = false;

    final provider = context.read<ExpenseProvider>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AppDialogShell(
              title: isEdit ? 'Edit category' : 'Add category',
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category name
                    const AppDialogLabel('Category name'),
                    const SizedBox(height: 8),

                    CommonTextField(
                      controller: nameController,
                      hintText: 'Enter category name',
                      fontSize: 13,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter category name';
                        }

                        final exists = provider.categories.any(
                          (c) =>
                              c.id != category?.id &&
                              c.name.trim().toLowerCase() ==
                                  value.trim().toLowerCase(),
                        );

                        // The list updates while saving, so skip it then.
                        return exists && !isSaving
                            ? 'Category already exists'
                            : null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Monthly limit
                    const AppDialogLabel(
                      'Monthly limit per employee (₹, optional)',
                    ),
                    const SizedBox(height: 8),

                    CommonTextField(
                      controller: limitController,
                      hintText: 'No limit',
                      fontSize: 13,
                      textInputType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return null;
                        }

                        final amount = double.tryParse(value.trim());

                        if (amount == null || amount <= 0) {
                          return 'Enter a valid limit';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // Bill compulsory
                    InkWell(
                      onTap: isSaving
                          ? null
                          : () {
                              setDialogState(() {
                                billCompulsory = !billCompulsory;
                              });
                            },
                      borderRadius: BorderRadius.circular(8),
                      child: Row(
                        children: [
                          Checkbox(
                            value: billCompulsory,
                            activeColor: _primary,
                            onChanged: isSaving
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      billCompulsory = value ?? false;
                                    });
                                  },
                          ),
                          const Expanded(
                            child: Text(
                              'Bill is compulsory',
                              style: TextStyle(
                                fontFamily: FontFamily.poppinsMedium,
                                fontSize: 13,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Active status - Edit only
                    if (isEdit)
                      InkWell(
                        onTap: isSaving
                            ? null
                            : () {
                                setDialogState(() {
                                  isActive = !isActive;
                                });
                              },
                        borderRadius: BorderRadius.circular(8),
                        child: Row(
                          children: [
                            Checkbox(
                              value: isActive,
                              activeColor: _primary,
                              onChanged: isSaving
                                  ? null
                                  : (value) {
                                      setDialogState(() {
                                        isActive = value ?? false;
                                      });
                                    },
                            ),
                            const Expanded(
                              child: Text(
                                'Active',
                                style: TextStyle(
                                  fontFamily: FontFamily.poppinsMedium,
                                  fontSize: 13,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 18),

                    // Actions
                    AppDialogActions(
                      cancelLabel: 'Cancel',
                      primaryLabel: isSaving
                          ? (isEdit ? 'Updating...' : 'Saving...')
                          : (isEdit ? 'Update category' : 'Save category'),

                      onCancel: () {
                        if (!isSaving) {
                          Navigator.pop(dialogContext);
                        }
                      },

                      onPrimary: () async {
                        if (isSaving) return;

                        if (!formKey.currentState!.validate()) {
                          return;
                        }

                        setDialogState(() {
                          isSaving = true;
                        });

                        try {
                          final limitText = limitController.text.trim();

                          final monthlyLimit = limitText.isEmpty
                              ? null
                              : double.tryParse(limitText);

                          final success = isEdit
                              ? await provider.updateCategory(
                                  id: category.id,
                                  name: nameController.text.trim(),
                                  monthlyLimit: monthlyLimit,
                                  needsReceipt: billCompulsory,
                                  isActive: isActive,
                                )
                              : await provider.addCategory(
                                  name: nameController.text.trim(),
                                  monthlyLimit: monthlyLimit,
                                  needsReceipt: billCompulsory,
                                  isActive: true,
                                );

                          if (!mounted || !dialogContext.mounted) return;

                          if (success) {
                            Navigator.pop(dialogContext);

                            _showMessage(
                              isEdit
                                  ? 'Category updated successfully'
                                  : 'Category added successfully',
                            );
                          } else {
                            setDialogState(() {
                              isSaving = false;
                            });

                            _showMessage(
                              provider.categoryActionError ??
                                  (isEdit
                                      ? 'Failed to update category'
                                      : 'Failed to add category'),
                            );
                          }
                        } catch (e) {
                          debugPrint('CATEGORY SAVE ERROR: $e');

                          if (!mounted || !dialogContext.mounted) return;

                          setDialogState(() {
                            isSaving = false;
                          });

                          _showMessage(
                            'Something went wrong. Please try again.',
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      // Wait for the close animation before disposing.
      Future.delayed(const Duration(milliseconds: 400), () {
        nameController.dispose();
        limitController.dispose();
      });
    });
  }

  // Category Information
  Widget _categoryInfo(String label, String value, {bool? isActive}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 16,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _textStyle(
              size: 9,
              color: AppColors.textGrey,
              font: FontFamily.poppinsMedium,
            ).copyWith(letterSpacing: 0.4),
          ),
        ),
        SizedBox(
          height: 20,
          child: Align(
            alignment: Alignment.topLeft,
            child: isActive == null
                ? Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _textStyle(size: 11, font: FontFamily.poppinsSemiBold),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFFE8F7EE)
                          : const Color(0xFFFFEEEE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      value,
                      style: _textStyle(
                        size: 10,
                        color: isActive
                            ? const Color(0xFF16834A)
                            : const Color(0xFFBA3030),
                        font: FontFamily.poppinsSemiBold,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

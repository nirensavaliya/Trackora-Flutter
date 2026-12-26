import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/screens/expenses/provider/expense_provider.dart';
import 'package:trackora/screens/expenses/receipt_viewer_screen.dart';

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

class _ExpensesScreenState extends State<ExpensesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  int selectedTab = 0;
  final Set<String> _selectedIds = {}; // Expenses ticked for claiming.
  String selectedStatus = 'All statuses';
  final List<String> statuses = [
    'All statuses',
    'Pending',
    'Approved',
    'Rejected',
    'Paid',
    'Cancelled',
  ];

  List<String> get availableTabs => [
    'My expenses',
    'Expense claims',
    'Advance requests',
  ];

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

  Future<void> _cancelAdvance(String id) async {
    final provider = context.read<ExpenseProvider>();

    // Ignore repeat taps while this advance is already cancelling.
    if (provider.cancellingAdvanceIds.contains(id)) return;

    final error = await provider.cancelAdvance(id);
    if (!mounted) return;

    _showMessage(error ?? 'Advance request cancelled');
  }

  Future<void> _deleteExpense(ExpenseItemModel item) async {
    final provider = context.read<ExpenseProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('"${item.title}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await provider.deleteExpense(item.itemId);
    if (!mounted) return;

    _showMessage(
      success
          ? 'Expense deleted'
          : provider.claimActionError ?? 'Failed to delete expense',
    );
  }

  bool _canClaim(ExpenseModel e) =>
      e is ExpenseItemModel && e.claimId.isEmpty && e.claimNumber.isEmpty;

  List<String> _unclaimedIds(ExpenseProvider provider) => provider.myClaims
      .whereType<ExpenseItemModel>()
      .where(_canClaim)
      .map((e) => e.itemId)
      .toList();

  // Ticked ids that are still unclaimed.
  List<String> _selection(ExpenseProvider provider) =>
      _unclaimedIds(provider).where(_selectedIds.contains).toList();

  Future<void> _claimSelected() async {
    final provider = context.read<ExpenseProvider>();
    final success = await provider.claimExpenses(_selection(provider));
    if (!mounted) return;

    if (success) setState(_selectedIds.clear);
    _showMessage(
      success
          ? 'Claim submitted for approval'
          : provider.claimActionError ?? 'Failed to claim expenses',
    );
  }

  Widget _buildSelectAll(ExpenseProvider provider) {
    final ids = _unclaimedIds(provider);
    if (ids.isEmpty) return const SizedBox.shrink();

    final selectedIds = _selection(provider);
    final count = selectedIds.length;

    final selectedAmount = provider.myClaims
        .where(
          (claim) =>
              claim is ExpenseItemModel && selectedIds.contains(claim.itemId),
        )
        .fold<double>(0, (total, claim) => total + claim.amount);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Checkbox(
            value: count == ids.length
                ? true
                : count == 0
                ? false
                : null,
            tristate: true,
            activeColor: _primary,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (_) {
              setState(() {
                if (count == ids.length) {
                  _selectedIds.clear();
                } else {
                  _selectedIds.addAll(ids);
                }
              });
            },
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                if (count == ids.length) {
                  _selectedIds.clear();
                } else {
                  _selectedIds.addAll(ids);
                }
              });
            },
            child: Text(
              'Select all',
              style: _textStyle(
                size: 12,
                color: AppColors.textDark,
                font: FontFamily.poppinsMedium,
              ),
            ),
          ),
          const Spacer(),
          if (count > 0)
            Text(
              '$count selected · ${_formatRupees(selectedAmount)}',
              style: _textStyle(
                size: 12,
                color: AppColors.textGrey,
                font: FontFamily.poppinsSemiBold,
              ),
            ),
        ],
      ),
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

  // Status dropdown and export, shown on "Expense claims".
  Widget _buildClaimFilters() {
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              border: Border.all(color: _border),
              borderRadius: BorderRadius.circular(11),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedStatus,
                isExpanded: true,
                style: _textStyle(size: 12, font: FontFamily.poppinsMedium),
                items: statuses.map((status) {
                  return DropdownMenuItem(value: status, child: Text(status));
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
        Expanded(child: _buildExportButton()),
      ],
    );
  }

  Future<void> _loadClaims() async {
    if (!mounted || selectedTab == 2) return;

    await context.read<ExpenseProvider>().fetchClaims(mine: selectedTab == 0);
  }

  List<ExpenseModel> get filteredClaims {
    final provider = context.read<ExpenseProvider>();
    final claims = selectedTab == 0 ? provider.myClaims : provider.allClaims;

    final query = _searchController.text.trim().toLowerCase();

    return claims.where((e) {
      // Status filter
      final matchesStatus =
          selectedStatus == 'All statuses' ||
          provider.statusOf(e).toLowerCase() == selectedStatus.toLowerCase();

      if (!matchesStatus) return false;

      // Search filter
      if (query.isEmpty) return true;

      final item = e is ExpenseItemModel ? e : null;

      final searchableText = [
        e.id,
        e.category,
        e.date,
        e.status,
        e.paidVia,
        provider.claimNumberOf(e),
        if (item != null) ...[
          item.title,
          item.merchant,
          item.billNumber,
          provider.itemText(item.itemId, 'costCenter'),
          provider.itemText(item.itemId, 'remark'),
        ],
      ].join(' ').toLowerCase();

      return searchableText.contains(query);
    }).toList();
  }

  // Add expense, or Edit expense when an item is passed.
  void showAddExpenseDialog(
    BuildContext context,
    ExpenseProvider provider,
    ValueChanged<String> showMessage, {
    ExpenseItemModel? item,
  }) {
    final categories = provider.categories
        .where((c) => c.isActive || c.id == item?.categoryId)
        .toList();

    if (categories.isEmpty) {
      provider.fetchCategories(); // Retry for the next tap.
      showMessage('No active expense categories available');
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddExpenseDialog(
        provider: provider,
        categories: categories,
        showMessage: showMessage,
        item: item,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: availableTabs.length,
      vsync: this,
      initialIndex: 0,
    );

    _tabController.addListener(_onTabChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ExpenseProvider>();

      _loadClaims();
      provider.fetchCategories();
      provider.fetchMyAdvances(refresh: true);
    });
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;

    final newIndex = _tabController.index;

    if (selectedTab != newIndex) {
      setState(() {
        selectedTab = newIndex;
        selectedStatus = 'All statuses';
        _selectedIds.clear();
      });

      if (newIndex == 2) {
        // Load Advance requests from API.
        context.read<ExpenseProvider>().fetchMyAdvances(refresh: true);
      } else if (newIndex == 0 || newIndex == 1) {
        // Load My expenses or Expense claims.
        _loadClaims();
      }
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();

    final isLoading =
        provider.isExporting ||
        provider.mine.isLoading ||
        provider.team.isLoading ||
        provider.cancellingIds.isNotEmpty ||
        provider.deletingIds.isNotEmpty ||
        provider.isClaiming ||
        provider.cancellingAdvanceIds.isNotEmpty ||
        provider.myAdvancesState.isLoading;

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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTabs(),
                  const SizedBox(height: 10),
                  if (selectedTab == 2) ...[
                    Align(
                      alignment: Alignment.centerRight,
                      child: AskAdvanceButton(showMessage: _showMessage),
                    ),
                    const SizedBox(height: 10),
                    Consumer<ExpenseProvider>(
                      builder: (context, provider, child) {
                        return _buildAdvanceRequests(provider);
                      },
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    selectedTab == 0 ? _buildActions() : _buildClaimFilters(),
                    const SizedBox(height: 10),
                    // Scrollable claims
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: _buildClaimsSection(provider),
                      ),
                    ),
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

  // Indian Rupee Formatting
  String _formatRupees(double amount) {
    return '₹${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';
  }

  // Tabs
  Widget _buildTabs() {
    final tabs = availableTabs;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: TabBar(
          controller: _tabController,
          isScrollable: false,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.label,
          indicatorWeight: 3,
          indicatorColor: _primary,
          indicatorPadding: const EdgeInsets.symmetric(horizontal: 12),
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          labelColor: _primary,
          unselectedLabelColor: AppColors.textGrey,
          labelStyle: _textStyle(size: 12, font: FontFamily.poppinsSemiBold),
          unselectedLabelStyle: _textStyle(
            size: 12,
            font: FontFamily.poppinsMedium,
          ),
          labelPadding: const EdgeInsets.symmetric(horizontal: 5),
          tabs: tabs.map((tab) {
            return Tab(
              child: Text(
                tab,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Actions and filters
  Widget _buildActions() {
    final count = _selection(context.read<ExpenseProvider>()).length;

    return Row(
      spacing: 5,
      children: [
        Expanded(
          flex: 5,
          child: CommonTextField(
            controller: _searchController,
            hintText: 'Search title, merchant or category',
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 42,
            child: OutlinedButton(
              // Enabled once an expense is ticked.
              onPressed: count == 0 ? null : _claimSelected,
              style: OutlinedButton.styleFrom(
                foregroundColor: _primary,
                side: BorderSide(color: _border),
                backgroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Text(
                count == 0 ? 'Claim' : 'Claim ($count)',
                maxLines: 1,
                style: _textStyle(
                  size: 12,
                  color: count == 0
                      ? _primary.withValues(alpha: 0.5)
                      : _primary,
                  font: FontFamily.poppinsSemiBold,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: SizedBox(
            height: 42,
            child: ElevatedButton(
              onPressed:
                  widget.onNewClaim ??
                  () {
                    showAddExpenseDialog(
                      context,
                      context.read<ExpenseProvider>(),
                      _showMessage,
                    );
                  },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Text(
                'Add expense',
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
    );
  }

  Widget _buildClaimsSection(ExpenseProvider provider) {
    final mine = selectedTab == 0;
    final state = mine ? provider.mine : provider.team;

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
        if (state.error != null)
          TextButton(
            onPressed: _loadClaims,
            child: Text('${state.error}\nTap to retry'),
          ),
        if (mine) _buildSelectAll(provider),
        _buildClaimsList(),
        if (state.isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(10),
            child: AppLoader(
              size: 45,
              color: AppColors.appColor,
              rippleCount: 3,
            ),
          )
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

  // Claims List - both tabs
  Widget _buildClaimsList() {
    final claims = filteredClaims;

    if (claims.isEmpty) {
      return Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 588),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(
          vertical: 38,
          horizontal: 20,
        ),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              color: _primary,
              size: 35,
            ),
            const SizedBox(height: 12),
            Text(
              'No expenses found',
              style: _textStyle(
                size: 14,
                font: FontFamily.poppinsSemiBold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Your expenses and claims will appear here.',
              textAlign: TextAlign.center,
              style: _textStyle(
                size: 11,
                color: AppColors.textGrey,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: claims.asMap().entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildClaimCard(entry.value, entry.key + 1),
        );
      }).toList(),
    );
  }

  Widget _buildClaimCard(ExpenseModel claim, int number) {
    final provider = context.read<ExpenseProvider>();
    final status = provider.statusOf(claim);
    final isMine = selectedTab == 0;
    // Only "My expenses" rows are items. Claim rows are plain claims.
    final ExpenseItemModel? item = claim is ExpenseItemModel ? claim : null;
    final canCancel = status.toLowerCase().contains('pending');

    final claimNumber = isMine
        ? item?.claimNumber ?? ''
        : provider.claimNumberOf(claim);

    // An expense without a claim can still be edited or deleted.
    final isClaimed =
        item != null && (item.claimId.isNotEmpty || claimNumber.isNotEmpty);

    final heading = isMine ? '#$number  EXPENSE TITLE' : 'CLAIM';
    final rawTitle = isMine ? item?.title ?? '' : claimNumber;
    final title = rawTitle.isEmpty ? '—' : rawTitle;

    Widget label(String text) {
      return Text(
        text,
        style: _textStyle(
          size: 11,
          color: AppColors.textGrey,
          font: FontFamily.poppinsMedium,
        ),
      );
    }

    Widget detail(String name, String value) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label(name),
          const SizedBox(height: 3),
          Text(
            value.trim().isEmpty ? '—' : value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _textStyle(
              size: 12,
              color: AppColors.textDark,
              font: FontFamily.poppinsSemiBold,
            ),
          ),
        ],
      );
    }

    Widget detailRow(Widget left, Widget right) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      );
    }

    Widget actionButton(String label, Color color, VoidCallback onPressed) {
      return SizedBox(
        height: 30,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            backgroundColor: Colors.white,
            side: BorderSide(color: color.withValues(alpha: 0.3)),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            minimumSize: const Size(58, 30),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            label,
            style: _textStyle(
              size: 11,
              color: color,
              font: FontFamily.poppinsSemiBold,
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 10),
            child: Row(
              children: [
                // Tick box for expenses that are not claimed yet.
                if (isMine && item != null && !isClaimed) ...[
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      value: _selectedIds.contains(item.itemId),
                      activeColor: _primary,
                      onChanged: (checked) => setState(() {
                        if (checked == true) {
                          _selectedIds.add(item.itemId);
                        } else {
                          _selectedIds.remove(item.itemId);
                        }
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: _textStyle(
                          size: 10,
                          color: AppColors.textGrey,
                          font: FontFamily.poppinsMedium,
                        ).copyWith(letterSpacing: 0.4),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _textStyle(size: 14, font: FontFamily.poppinsBold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'AMOUNT',
                      style: _textStyle(
                        size: 10,
                        color: AppColors.textGrey,
                        font: FontFamily.poppinsMedium,
                      ).copyWith(letterSpacing: 0.4),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatRupees(claim.amount),
                      style: _textStyle(
                        size: 17,
                        color: _primary,
                        font: FontFamily.poppinsBold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Divider(height: 1, color: _border),

          // Details
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 10, 13, 11),
            child: Column(
              children: isMine
                  ? [
                      detailRow(
                        detail('Category', claim.category),
                        detail('Date', claim.date),
                      ),
                      const SizedBox(height: 10),
                      detailRow(
                        detail('Merchant', item?.merchant ?? ''),
                        detail('Bill number', item?.billNumber ?? ''),
                      ),
                    ]
                  : [
                      detailRow(
                        detail('Date', claim.date),
                        detail('Category', claim.category),
                      ),
                      const SizedBox(height: 10),
                      detailRow(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            label('Status'),
                            const SizedBox(height: 3),
                            _buildStatus(status),
                          ],
                        ),
                        detail('Paid via', claim.paidVia),
                      ),
                    ],
            ),
          ),

          Divider(height: 1, color: _border),

          // My expenses: claim number and status, or Edit and Delete.
          // Expense claims: View and Cancel.
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 9, 13, 10),
            child: isMine
                ? Row(
                    children: [
                      Expanded(
                        child: Text(
                          isClaimed ? 'Claim  $claimNumber' : 'Not claimed',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _textStyle(
                            size: 12,
                            color: isClaimed ? null : AppColors.textGrey,
                            font: isClaimed
                                ? FontFamily.poppinsBold
                                : FontFamily.poppinsMedium,
                          ),
                        ),
                      ),
                      if (isClaimed)
                        _buildStatus(status)
                      else if (item != null) ...[
                        actionButton('Edit', _primary, () {
                          showAddExpenseDialog(
                            context,
                            provider,
                            _showMessage,
                            item: item,
                          );
                        }),
                        const SizedBox(width: 8),
                        actionButton(
                          'Delete',
                          const Color(0xFFBA3030),
                          () => _deleteExpense(item),
                        ),
                      ],
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      actionButton('View', _primary, () {
                        if (widget.onView != null) {
                          widget.onView!(claim);
                        } else {
                          _showClaimDetails(claim);
                        }
                      }),
                      if (canCancel) ...[
                        const SizedBox(width: 8),
                        actionButton(
                          'Cancel',
                          const Color(0xFFBA3030),
                          () => _cancelClaim(claim),
                        ),
                      ],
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

  Widget _buildAdvanceRequests(ExpenseProvider provider) {
    final state = provider.myAdvancesState;
    final advances = provider.myAdvances;

    String dateText(DateTime? date) {
      if (date == null) return '-';
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }

    String money(double amount) => _formatRupees(amount);

    Widget statusBadge(String status) {
      final normalized = status.toUpperCase();

      final Color bg = normalized == 'APPROVED'
          ? const Color(0xFFE5F5EC)
          : normalized == 'REJECTED' || normalized == 'CANCELLED'
          ? const Color(0xFFFCE8E8)
          : normalized == 'PAID'
          ? const Color(0xFFE5F0FC)
          : const Color(0xFFFFF2DE);

      final Color fg = normalized == 'APPROVED'
          ? const Color(0xFF16834A)
          : normalized == 'REJECTED' || normalized == 'CANCELLED'
          ? const Color(0xFFBA3030)
          : normalized == 'PAID'
          ? const Color(0xFF2466A5)
          : const Color(0xFFB7791F);

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          status.isEmpty ? 'PENDING' : status.toUpperCase(),
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 9,
            color: fg,
          ),
        ),
      );
    }

    Widget detail(String label, String value, {bool highlight = false}) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: _textStyle(
                size: 10,
                color: AppColors.textGrey,
                font: FontFamily.poppinsMedium,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value.isEmpty ? '-' : value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _textStyle(
                size: highlight ? 15 : 12,
                color: highlight ? _primary : AppColors.textDark,
                font: FontFamily.poppinsSemiBold,
              ),
            ),
          ],
        ),
      );
    }

    Widget advanceCard(dynamic advance) {
      final canCancel = advance.status.toUpperCase() == 'PENDING';

      final number = advance.advanceNumber.isEmpty
          ? 'ADV-${advance.id}'
          : advance.advanceNumber;

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 7,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
              child: Row(
                children: [
                  Container(
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      color: _primary.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: _primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          number,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _textStyle(
                            size: 13,
                            font: FontFamily.poppinsBold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 11,
                              color: AppColors.textGrey,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              dateText(advance.createdAt),
                              style: _textStyle(
                                size: 10,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  statusBadge(advance.status),
                ],
              ),
            ),

            Divider(height: 1, color: _border),

            // Amount details
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
              child: Row(
                children: [
                  detail(
                    'REQUESTED AMOUNT',
                    money(advance.amount),
                    highlight: true,
                  ),
                  const SizedBox(width: 12),
                  detail('LEFT TO SETTLE', money(advance.balance)),
                ],
              ),
            ),

            // Purpose
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 0, 13, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F9F8),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PURPOSE',
                      style: _textStyle(
                        size: 9,
                        color: AppColors.textGrey,
                        font: FontFamily.poppinsSemiBold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      advance.purpose.isEmpty ? '-' : advance.purpose,
                      style: _textStyle(size: 12),
                    ),
                  ],
                ),
              ),
            ),

            Divider(height: 1, color: _border),

            // Footer action
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 9, 13, 10),
              child: Row(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 15,
                    color: AppColors.textGrey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Advance request',
                      style: _textStyle(size: 10, color: AppColors.textGrey),
                    ),
                  ),
                  if (canCancel)
                    SizedBox(
                      height: 32,
                      child: OutlinedButton(
                        onPressed: () => _cancelAdvance(advance.id),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFBA3030),
                          side: BorderSide(
                            color: const Color(
                              0xFFBA3030,
                            ).withValues(alpha: 0.3),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: _textStyle(
                            size: 11,
                            color: const Color(0xFFBA3030),
                            font: FontFamily.poppinsSemiBold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (state.error != null && advances.isEmpty) {
      return Expanded(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => provider.fetchMyAdvances(refresh: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (advances.isEmpty) {
      return Expanded(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: _primary,
                size: 35,
              ),
              const SizedBox(height: 12),
              Text(
                'No advance requests found',
                style: _textStyle(
                  size: 14,
                  font: FontFamily.poppinsSemiBold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Your advance requests will appear here.',
                style: _textStyle(
                  size: 11,
                  color: AppColors.textGrey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Expanded(
      child: Column(
        children: [
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                state.error!,
                style: _textStyle(size: 11, color: const Color(0xFFBA3030)),
              ),
            ),
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 2, bottom: 12),
              itemCount: advances.length,
              itemBuilder: (context, index) {
                return advanceCard(advances[index]);
              },
            ),
          ),
          if (state.isLoadingMore)
            const Padding(
              padding: EdgeInsets.all(10),
              child: AppLoader(
                size: 45,
                color: AppColors.appColor,
                rippleCount: 3,
              ),
            )
          else if (state.hasMore)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: state.isFetching
                    ? null
                    : () => provider.fetchMyAdvances(),
                child: const Text('Load more'),
              ),
            ),
        ],
      ),
    );
  }
}

class AskAdvanceButton extends StatelessWidget {
  final ValueChanged<String> showMessage;

  const AskAdvanceButton({super.key, required this.showMessage});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ElevatedButton(
        onPressed: () => showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => _AdvanceRequestDialog(
            provider: context.read<ExpenseProvider>(),
            showMessage: showMessage,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.appColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Text(
          'Ask for an advance',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 12),
        ),
      ),
    );
  }
}

class _AddExpenseDialog extends StatefulWidget {
  final ExpenseProvider provider;
  final List<ExpenseCategoryModel> categories;
  final ValueChanged<String> showMessage;
  final ExpenseItemModel? item; // null = new expense

  const _AddExpenseDialog({
    required this.provider,
    required this.categories,
    required this.showMessage,
    this.item,
  });

  @override
  State<_AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<_AddExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _costCenter = TextEditingController();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _billNumber = TextEditingController();
  final _merchant = TextEditingController();
  final _remark = TextEditingController();

  late String _categoryId = widget.categories.first.id;
  DateTime _date = DateTime.now();
  PlatformFile? _bill;
  List<ExpenseReceipt> _existing = []; // Bills already saved.
  bool _saving = false;

  bool get _isEdit => widget.item != null;

  ExpenseCategoryModel get _category =>
      widget.categories.firstWhere((c) => c.id == _categoryId);

  @override
  void initState() {
    super.initState();

    final item = widget.item;
    if (item == null) return;

    if (widget.categories.any((c) => c.id == item.categoryId)) {
      _categoryId = item.categoryId;
    }
    _costCenter.text = widget.provider.itemText(item.itemId, 'costCenter');
    _title.text = item.title;
    _amount.text = item.amount == item.amount.roundToDouble()
        ? item.amount.toStringAsFixed(0)
        : item.amount.toString();
    _billNumber.text = item.billNumber;
    _merchant.text = item.merchant;
    _remark.text = widget.provider.itemText(item.itemId, 'remark');
    _date = DateTime.tryParse(item.rawDate) ?? _date;
    _existing = List.of(item.receipts);
  }

  @override
  void dispose() {
    for (final c in [
      _costCenter,
      _title,
      _amount,
      _billNumber,
      _merchant,
      _remark,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  TextStyle _style(double size, {Color? color, String? font}) => TextStyle(
    fontFamily: font ?? FontFamily.poppinsMedium,
    fontSize: size,
    color: color ?? AppColors.textDark,
  );

  Future<void> _save({bool addAnother = false, bool claim = false}) async {
    if (_saving || !_formKey.currentState!.validate()) return;

    if (_category.needsReceipt && _bill == null && _existing.isEmpty) {
      widget.showMessage('Please attach the required bill');
      return;
    }

    setState(() => _saving = true);

    final savedId = await widget.provider.saveExpense(
      id: widget.item?.itemId,
      categoryId: _categoryId,
      title: _title.text,
      date: _date,
      amount: double.parse(_amount.text.trim()),
      costCenter: _costCenter.text,
      billNumber: _billNumber.text,
      merchant: _merchant.text,
      remark: _remark.text,
      keptReceipts: _existing,
      bill: _bill,
    );

    if (!mounted) return;

    if (savedId == null) {
      setState(() => _saving = false);
      widget.showMessage(
        widget.provider.claimActionError ?? 'Failed to save expense',
      );
      return;
    }

    if (claim) {
      final claimed =
          savedId.isNotEmpty && await widget.provider.claimExpenses([savedId]);
      if (!mounted) return;

      // The expense is saved either way, so close to avoid a duplicate.
      widget.showMessage(
        claimed
            ? 'Claim submitted for approval'
            : 'Saved, but not claimed. '
                  '${widget.provider.claimActionError ?? 'Claim it from the list.'}',
      );
      Navigator.pop(context);
      return;
    }

    widget.showMessage(_isEdit ? 'Expense updated' : 'Expense saved');

    if (!addAnother) {
      Navigator.pop(context);
      return;
    }

    // Keep category, date and cost center for the next expense.
    setState(() {
      _title.clear();
      _amount.clear();
      _billNumber.clear();
      _merchant.clear();
      _remark.clear();
      _bill = null;
      _saving = false;
    });
  }

  Future<void> _pickDate() async {
    final first = DateTime(2020);
    final last = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      // A saved date outside the range would crash the picker.
      initialDate: _date.isAfter(last) || _date.isBefore(first) ? last : _date,
      firstDate: first,
      lastDate: last,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.appColor,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppColors.textDark,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickBill() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (file != null && mounted) setState(() => _bill = file);
  }

  Widget _field(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [AppDialogLabel(label), const SizedBox(height: 8), child],
  );

  Widget _pair(Widget left, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 12),
      Expanded(child: right),
    ],
  );

  Widget _text(
    String label,
    TextEditingController controller,
    String hint, {
    String? requiredMessage,
  }) {
    return _field(
      label,
      CommonTextField(
        controller: controller,
        hintText: hint,
        fontSize: 13,
        textInputAction: TextInputAction.next,
        validator: (value) =>
            requiredMessage != null && (value ?? '').trim().isEmpty
            ? requiredMessage
            : null,
      ),
    );
  }

  Widget _button(String label, VoidCallback? onPressed, {bool filled = false}) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(11),
    );
    final text = Text(
      label,
      style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 12),
    );

    return filled
        ? ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: shape,
            ),
            child: text,
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.appColor,
              side: BorderSide(color: AppColors.border),
              shape: shape,
            ),
            child: text,
          );
  }

  @override
  Widget build(BuildContext context) {
    final category = _category;
    final date =
        '${_date.day.toString().padLeft(2, '0')}/'
        '${_date.month.toString().padLeft(2, '0')}/${_date.year}';

    return PopScope(
      canPop: !_saving,
      child: AppDialogShell(
        title: _isEdit ? 'Edit expense' : 'Add expense',
        maxWidth: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              _pair(
                _field(
                  'Expense category *',
                  DropdownButtonFormField<String>(
                    initialValue: _categoryId,
                    isExpanded: true,
                    decoration: appDialogFieldDecoration(),
                    style: _style(12),
                    items: widget.categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() {
                              _categoryId = value;
                              _bill = null;
                            });
                          },
                  ),
                ),
                _field(
                  'Expense date *',
                  InkWell(
                    onTap: _saving ? null : _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F8F7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(date, style: _style(12))),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 15,
                            color: AppColors.textGrey,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _text(
                'Expense title *',
                _title,
                'e.g. Client visit cab',
                requiredMessage: 'Enter expense title',
              ),
              _pair(
                _field(
                  'Amount (₹) *',
                  CommonTextField(
                    controller: _amount,
                    hintText: 'e.g. 450',
                    fontSize: 13,
                    textInputType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      final n = double.tryParse((value ?? '').trim());
                      return n == null || n <= 0
                          ? 'Enter a valid amount'
                          : null;
                    },
                  ),
                ),
                _text(
                  'Bill number *',
                  _billNumber,
                  'e.g. INV-98214',
                  requiredMessage: 'Enter bill number',
                ),
              ),
              _pair(
                _text('Cost center', _costCenter, 'e.g. Sales'),
                _text('Merchant name', _merchant, 'e.g. Shree Travels'),
              ),
              _field(
                'Remark',
                CommonTextField(
                  controller: _remark,
                  hintText: '',
                  fontSize: 13,
                  maxLine: 3,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                ),
              ),
              if (category.monthlyLimit != null)
                Text(
                  'Monthly limit for ${category.name}: ${category.limitText}',
                  style: _style(11, color: AppColors.textGrey),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  _button(
                    _bill?.name ?? 'Attach bill (photo or PDF)',
                    _saving ? null : _pickBill,
                  ),
                  // Saved bills, each with a remove (x) button.
                  for (final r in _existing)
                    InputChip(
                      label: Text(
                        r.name.isEmpty ? 'Expense receipt' : r.name,
                        overflow: TextOverflow.ellipsis,
                        style: _style(11),
                      ),
                      onDeleted: _saving
                          ? null
                          : () => setState(() => _existing.remove(r)),
                    ),
                  Text(
                    category.needsReceipt
                        ? 'A bill is needed for this category.'
                        : 'Bill attachment is optional.',
                    style: _style(11, color: AppColors.textGrey),
                  ),
                ],
              ),
              if (_saving) const LinearProgressIndicator(),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _button(
                      'Cancel',
                      _saving ? null : () => Navigator.pop(context),
                    ),
                    _button('Save', _saving ? null : () => _save()),
                    if (!_isEdit)
                      _button(
                        'Save & add another',
                        _saving ? null : () => _save(addAnother: true),
                      ),
                    // Saves first, then claims this expense.
                    _button(
                      'Claim',
                      _saving ? null : () => _save(claim: true),
                      filled: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdvanceRequestDialog extends StatefulWidget {
  final ExpenseProvider provider;
  final ValueChanged<String> showMessage;

  const _AdvanceRequestDialog({
    required this.provider,
    required this.showMessage,
  });

  @override
  State<_AdvanceRequestDialog> createState() => _AdvanceRequestDialogState();
}

class _AdvanceRequestDialogState extends State<_AdvanceRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _purpose = TextEditingController();

  bool _sending = false;
  String? _error; // Shown inside the dialog, e.g. "Max 3 open advances".

  @override
  void dispose() {
    _amount.dispose();
    _purpose.dispose();
    super.dispose();
  }

  double? get _parsedAmount {
    final n = double.tryParse(_amount.text.replaceAll(',', '').trim());
    return n != null && n.isFinite && n > 0 ? n : null;
  }

  Future<void> _send() async {
    if (_sending || !_formKey.currentState!.validate()) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    final success = await widget.provider.requestAdvance(
      amount: _parsedAmount!,
      purpose: _purpose.text,
    );

    if (success) {
      widget.showMessage('Advance request sent');
      if (mounted) Navigator.pop(context);
      return;
    }

    if (!mounted) return;

    setState(() {
      _sending = false;
      _error = widget.provider.advanceRequestError ?? 'Failed to send request';
    });
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(11),
    );
    final buttonText = TextStyle(
      fontFamily: FontFamily.poppinsSemiBold,
      fontSize: 13,
    );

    return PopScope(
      canPop: !_sending,
      child: AppDialogShell(
        title: 'Ask for an advance',
        maxWidth: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppDialogLabel('Amount (₹)'),
              const SizedBox(height: 8),
              CommonTextField(
                controller: _amount,
                hintText: '',
                fontSize: 13,
                textInputType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                validator: (_) =>
                    _parsedAmount == null ? 'Enter a valid amount' : null,
              ),
              const SizedBox(height: 14),
              const AppDialogLabel('What is it for?'),
              const SizedBox(height: 8),
              CommonTextField(
                controller: _purpose,
                hintText: 'e.g. Client visit to Pune, 2 days',
                fontSize: 13,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Enter what the advance is for'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsMedium,
                    fontSize: 12,
                    color: const Color(0xFFBA3030),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    OutlinedButton(
                      onPressed: _sending ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.appColor,
                        side: BorderSide(color: AppColors.border),
                        shape: shape,
                      ),
                      child: Text('Cancel', style: buttonText),
                    ),
                    ElevatedButton(
                      onPressed: _sending ? null : _send,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.appColor,
                        foregroundColor: Colors.white,
                        shape: shape,
                      ),
                      child: _sending
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text('Send request', style: buttonText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

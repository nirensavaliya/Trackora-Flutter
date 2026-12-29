import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/exits/provider/exit_provider.dart';

import '../../core/constants/App_Font.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_loader.dart';
import '../../core/widgets/common_textfild.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../data/models/exit_model.dart';
import '../../data/models/exit_start_model.dart';
import '../../data/models/exit_task_model.dart';
import '../../data/models/full_final_model.dart';
import '../../data/models/resignation_model.dart';
import '../Employee/Provider/employee_provider.dart';

class ExitsScreen extends StatefulWidget {
  const ExitsScreen({super.key});

  @override
  State<ExitsScreen> createState() => _ExitsScreenState();
}

class _ExitsScreenState extends State<ExitsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _noticePeriodController = TextEditingController();
  final TextEditingController _loginAllowedController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final Color primary = AppColors.appColor;
  final Color border = const Color(0xFFE5ECEA);
  final Color textDark = AppColors.textDark;
  final Color textGrey = AppColors.textGrey;

  int _lastTabIndex = 0;

  String _selectedState = 'IN_PROGRESS';

  // Exit state filter: API value -> tab label
  static const Map<String, String> _exitStates = {
    'IN_REVIEW': 'In review',
    'IN_PROGRESS': 'In progress',
    'EXITED': 'Exited',
    'REJOINED': 'Rejoined',
    'REVERTED': 'Exit reverted',
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);

    // Load only the first tab when the screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadTabData(_tabController.index);
    });
  }

  void _onTabChanged() {
    // The listener can fire twice for one tap, so ignore repeats
    if (_tabController.index == _lastTabIndex) return;

    _lastTabIndex = _tabController.index;
    FocusScope.of(context).unfocus(); // close the keyboard
    _loadTabData(_lastTabIndex);
  }

  void _loadTabData(int index) {
    final provider = context.read<ExitProvider>();

    switch (index) {
      case 0:
        if (!provider.isLoading) provider.fetchExits();
        break;
      case 1:
        if (!provider.isResignationsLoading) {
          provider.fetchResignations(scope: 'team');
        }
        break;
      case 2:
        if (!provider.isSettingsLoading && !provider.isSettingsSaving) {
          _loadExitSettings();
        }
        break;
    }
  }

  // Load Notice Rules into the text fields
  Future<void> _loadExitSettings() async {
    final provider = context.read<ExitProvider>();

    await provider.fetchExitSettings();

    if (!mounted || !provider.hasLoadedSettings) return;

    _noticePeriodController.text = provider.defaultNoticeDays.toString();
    _loginAllowedController.text = provider.loginGraceDays.toString();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged); // add this line
    _tabController.dispose();
    _searchController.dispose();
    _noticePeriodController.dispose();
    _loginAllowedController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmRevertExit(ExitModel exit) async {
    final provider = context.read<ExitProvider>();
    if (provider.revertingEmployeeId != null) return;

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Revert exit',
      message: 'Revert the exit for ${exit.name}?',
      cancelLabel: 'Cancel',
      confirmLabel: 'Revert',
    );

    if (confirmed != true || !mounted) return;

    final success = await provider.revertExit(exit.employeeId);

    if (!mounted) return;

    _showMessage(
      success
          ? 'Exit reverted successfully.'
          : (provider.revertExitError ?? 'Unable to revert exit.'),
    );
  }

  Future<void> _confirmRejoin(ExitModel exit) async {
    final provider = context.read<ExitProvider>();
    if (provider.rejoiningEmployeeId != null) return;

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Rejoin employee',
      message: 'Rejoin ${exit.name}?',
      cancelLabel: 'Cancel',
      confirmLabel: 'Rejoin',
    );

    if (confirmed != true || !mounted) return;

    final success = await provider.rejoinEmployee(exit.employeeId);

    if (!mounted) return;

    _showMessage(
      success
          ? 'Employee rejoined successfully.'
          : (provider.rejoinError ?? 'Unable to rejoin employee.'),
    );
  }

  Future<void> _confirmLockFullFinal(ExitModel exit) async {
    final provider = context.read<ExitProvider>();

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Lock full & final',
      message: 'Lock the settlement for ${exit.name}? Check the figures first.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Lock',
    );

    if (confirmed != true || !mounted) return;

    final success = await provider.lockFullFinal(exit.employeeId);

    // A failure is shown inside the exit dialog.
    if (mounted && success) {
      _showMessage('Full & final locked.');
    }
  }

  // Save Notice Rules
  Future<void> _saveNoticeRules() async {
    // Do not overwrite server values if they were never loaded.
    if (!context.read<ExitProvider>().hasLoadedSettings) {
      await _loadExitSettings();

      if (!mounted) return;

      final provider = context.read<ExitProvider>();
      _showMessage(
        provider.hasLoadedSettings
            ? 'Current rules loaded. Check the values and save again.'
            : (provider.settingsError ?? 'Unable to load notice rules.'),
      );
      return;
    }

    final noticePeriod = int.tryParse(_noticePeriodController.text.trim());

    final loginAllowed = int.tryParse(_loginAllowedController.text.trim());

    if (noticePeriod == null || noticePeriod < 0) {
      _showMessage('Please enter a valid notice period.');
      return;
    }

    if (loginAllowed == null || loginAllowed < 0) {
      _showMessage('Please enter valid login allowed days.');
      return;
    }

    final success = await context.read<ExitProvider>().updateExitSettings(
      defaultNoticeDays: noticePeriod,
      loginGraceDays: loginAllowed,
    );

    if (!mounted) return;

    if (success) {
      _showMessage('Notice rules saved successfully.');
    } else {
      final error = context.read<ExitProvider>().settingsError;
      _showMessage(error ?? 'Unable to save notice rules.');
    }
  }

  String _formatExitDate(String? date) {
    if (date == null || date.isEmpty) return '-';

    final parsed = DateTime.tryParse(date);
    if (parsed == null) return date;

    return '${parsed.year}-'
        '${parsed.month.toString().padLeft(2, '0')}-'
        '${parsed.day.toString().padLeft(2, '0')}';
  }

  List<ExitModel> _searchExits(List<ExitModel> exits) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return exits;

    return exits.where((e) {
      return [
        e.name,
        e.employeeCode,
        e.punchCode,
        e.designation,
        e.department,
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Exits',
        onTap: null,
        showAction: false,
        decorated: true,
      ),
      body: Stack(
        children: [
          SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: 16),

                // Tabs
                _buildTabs(),

                const SizedBox(height: 8),

                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildExitList(),
                      _buildResignations(),
                      _buildSettings(),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Loader overlay
          Positioned.fill(
            child: Selector<ExitProvider, bool>(
              selector: (_, p) =>
                  (p.isLoading && p.exits.isEmpty) ||
                  (p.isResignationsLoading && p.resignations.isEmpty) ||
                  p.isSettingsLoading ||
                  p.isSettingsSaving,
              builder: (_, showLoader, _) => showLoader
                  ? const AppLoaderOverlay()
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchRow() {
    return Row(
      spacing: 5,
      children: [
        Expanded(
          child: SizedBox(
            height: 49,
            child: CommonTextField(
              controller: _searchController,
              hintText: 'Search',
              fontSize: 11,
              borderRadius: 10,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
              prefix: Icon(Icons.search, size: 17, color: textGrey),
              suffix: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      icon: Icon(Icons.close, size: 16, color: textGrey),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
            ),
          ),
        ),
        _buildCardButton(
          'Add exit request',
          filled: true,
          icon: Icons.add,
          onTap: _showStartExitDialog,
        ),
      ],
    );
  }

  // Tabs
  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: TabBar(
        controller: _tabController,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: primary,
        indicatorWeight: 3,
        labelColor: primary,
        unselectedLabelColor: textGrey,
        labelStyle: const TextStyle(fontFamily: 'Inter_SemiBold', fontSize: 12),
        unselectedLabelStyle: const TextStyle(
          fontFamily: FontFamily.poppinsMedium,
          fontSize: 12,
        ),
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Exit process'),
          Tab(text: 'Resignations'),
          Tab(text: 'Settings'),
        ],
      ),
    );
  }

  Widget _buildStateFilter(List<ExitModel> exits) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _exitStates.entries.map((entry) {
          final selected = entry.key == _selectedState;
          final count = exits.where((e) => e.state == entry.key).length;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _selectedState = entry.key),
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: selected ? primary : Colors.transparent,
                    width: 3,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    entry.value,
                    style: TextStyle(
                      fontFamily: 'Inter_SemiBold',
                      fontSize: 12,
                      color: selected ? primary : textGrey,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F0FA),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        fontFamily: 'Inter_Bold',
                        fontSize: 10,
                        color: Color(0xFF1F5F99),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSettings() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: border),
            ),
            child: TabBar(
              splashFactory: NoSplash.splashFactory,
              overlayColor: WidgetStateProperty.all(Colors.transparent),
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: primary,
              indicatorWeight: 3,
              labelColor: primary,
              unselectedLabelColor: textGrey,
              labelStyle: const TextStyle(
                fontFamily: 'Inter_SemiBold',
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 12,
              ),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'Exit reasons'),
                Tab(text: 'Exit policy'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [const ExitReasonsTab(), _buildNoticeRules()],
            ),
          ),
        ],
      ),
    );
  }

  // Exit List
  Widget _buildExitList() {
    return Consumer<ExitProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading && provider.exits.isEmpty) {
          return const SizedBox.shrink();
        }

        if (provider.errorMessage != null && provider.exits.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  provider.errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 12,
                    color: textGrey,
                  ),
                ),
                TextButton(
                  onPressed: provider.fetchExits,
                  child: Text('Retry', style: TextStyle(color: primary)),
                ),
              ],
            ),
          );
        }

        final searched = _searchExits(provider.exits);
        final filtered = searched
            .where((e) => e.state == _selectedState)
            .toList();

        return RefreshIndicator(
          color: primary,
          onRefresh: provider.fetchExits,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSearchRow(),

                const SizedBox(height: 12),

                _buildStateFilter(searched),

                const SizedBox(height: 14),

                if (filtered.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      // your new lines go here
                      _searchQuery.trim().isEmpty
                          ? 'No ${_exitStates[_selectedState]!.toLowerCase()} records'
                          : 'No matches in ${_exitStates[_selectedState]!.toLowerCase()}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter_SemiBold',
                        fontSize: 13,
                        color: textDark,
                      ),
                    ),
                  )
                else
                  ...filtered.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildEmployeeCard(entry.value, entry.key + 1),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Employee Card
  Widget _buildEmployeeCard(ExitModel exit, int serialNo) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$serialNo. ${exit.name}',
            style: TextStyle(
              fontFamily: 'Inter_SemiBold',
              fontSize: 13,
              color: textDark,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _orDash(exit.designation),
            style: TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 10,
              color: textGrey,
            ),
          ),

          const SizedBox(height: 10),
          Divider(color: border, height: 1),
          const SizedBox(height: 10),

          _buildInfoRow(
            _buildInfo(
              Icons.badge_outlined,
              'Employee code',
              _orDash(exit.employeeCode),
            ),
            _buildInfo(
              Icons.fingerprint_rounded,
              'Punch code',
              _orDash(exit.punchCode),
            ),
          ),
          const SizedBox(height: 14),

          _buildInfoRow(
            _buildInfo(
              Icons.logout_rounded,
              'Exit type & reason',
              _titleCase(exit.exitType),
              subtitle: _orDash(exit.reason),
            ),
            _buildInfo(
              Icons.person_outline_rounded,
              'Requested by & remark',
              _orDash(exit.requestedBy),
              subtitle: exit.remark,
            ),
          ),
          const SizedBox(height: 14),

          _buildInfoRow(
            _buildInfo(
              Icons.event_note_outlined,
              'Notice date',
              _formatExitDate(exit.noticeDate),
            ),
            _buildInfo(
              Icons.calendar_today_outlined,
              'Last working date',
              _formatExitDate(exit.lastWorkingDay),
            ),
          ),
          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (exit.state == 'IN_PROGRESS' || exit.state == 'EXITED')
                _buildCardButton(
                  'Open',
                  filled: true,
                  onTap: () => _showExitDetailsDialog(exit),
                ),
              if (exit.state == 'IN_PROGRESS') ...[
                const SizedBox(width: 8),
                _buildCardButton(
                  context.read<ExitProvider>().revertingEmployeeId ==
                          exit.employeeId
                      ? 'Reverting...'
                      : 'Revert exit',
                  onTap: () => _confirmRevertExit(exit),
                ),
              ],
              if (exit.state == 'EXITED') ...[
                const SizedBox(width: 8),
                _buildCardButton(
                  context.read<ExitProvider>().rejoiningEmployeeId ==
                          exit.employeeId
                      ? 'Rejoining...'
                      : 'Rejoin',
                  onTap: () => _confirmRejoin(exit),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _orDash(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  // RESIGNATION -> Resignation
  String _titleCase(String value) {
    if (value.isEmpty) return '-';
    final text = value.replaceAll('_', ' ').toLowerCase();
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  Widget _buildInfoRow(Widget left, Widget right) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 10),
        Expanded(child: right),
      ],
    );
  }

  Widget _buildCardButton(
    String title, {
    required VoidCallback onTap,
    bool filled = false,
    IconData? icon,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: filled ? primary : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: filled ? primary : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: filled ? Colors.white : textDark),
              const SizedBox(width: 6),
            ],
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Inter_SemiBold',
                fontSize: 13,
                color: filled ? Colors.white : textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Employee Information
  Widget _buildInfo(
    IconData icon,
    String label,
    String value, {
    String? subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: primary),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  fontSize: 10,
                  color: textGrey,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter_SemiBold',
            fontSize: 12,
            color: textDark,
          ),
        ),
        if (subtitle != null && subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 10,
              color: textGrey,
            ),
          ),
        ],
      ],
    );
  }

  // Resignations
  Widget _buildResignations() {
    return Consumer<ExitProvider>(
      builder: (context, provider, child) {
        if (provider.isResignationsLoading && provider.resignations.isEmpty) {
          return const SizedBox.shrink();
        }

        if (provider.resignationError != null &&
            provider.resignations.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 35, color: textGrey),
                const SizedBox(height: 10),
                Text(
                  provider.resignationError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 12,
                    color: textGrey,
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => provider.fetchResignations(scope: 'team'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: primary,
          onRefresh: () => provider.fetchResignations(scope: 'team'),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (provider.resignations.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 38,
                          color: textGrey,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No resignation requests found',
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsSemiBold,
                            fontSize: 13,
                            color: textDark,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...provider.resignations.map(
                    (resignation) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildResignationCard(resignation),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildResignationCard(ResignationModel resignation) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Employee Details + Status
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resignation.employeeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 12,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      resignation.employeeCode,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 10,
                        color: textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _buildResignationStatus(resignation.status),
            ],
          ),

          const SizedBox(height: 9),
          Divider(color: border, height: 1),
          const SizedBox(height: 10),

          // Reason + Last Day
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildInfo(
                  Icons.description_outlined,
                  'Reason',
                  resignation.reason,
                ),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: textGrey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Last day',
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsMedium,
                              fontSize: 11,
                              color: textGrey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatExitDate(resignation.proposedLastDay),
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsSemiBold,
                              fontSize: 12,
                              color: textDark,
                            ),
                          ),
                          Text(
                            '${resignation.noticeDays} days notice',
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsRegular,
                              fontSize: 10,
                              color: textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // // Decision Comment
          // if (resignation.decisionComment?.trim().isNotEmpty ?? false) ...[
          //   const SizedBox(height: 10),
          //   Divider(color: border, height: 1),
          //   const SizedBox(height: 9),
          //   _buildInfo(
          //     Icons.comment_outlined,
          //     'Decision comment',
          //     resignation.decisionComment!.trim(),
          //   ),
          // ],
        ],
      ),
    );
  }

  Widget _buildResignationStatus(String status) {
    final normalized = status.toUpperCase();

    final Color statusColor;
    final Color background;
    final Color outline;

    switch (normalized) {
      case 'APPROVED':
        statusColor = const Color(0xFF21845B);
        background = const Color(0xFFE7F6EE);
        outline = const Color(0xFFB8E3CA);
        break;

      case 'REJECTED':
        statusColor = const Color(0xFFC44444);
        background = const Color(0xFFFFEEEE);
        outline = const Color(0xFFF2C4C4);
        break;

      case 'WITHDRAWN':
        statusColor = textGrey;
        background = const Color(0xFFF0F1F2);
        outline = const Color(0xFFE0E2E4);
        break;

      case 'COMPLETED':
        statusColor = primary;
        background = const Color(0xFFE8F5F2);
        outline = const Color(0xFFB9DED4);
        break;

      default:
        statusColor = const Color(0xFFAD7019);
        background = const Color(0xFFFFF3DF);
        outline = const Color(0xFFF3D9A9);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: outline),
      ),
      child: Text(
        normalized.replaceAll('_', ' '),
        style: TextStyle(
          fontFamily: FontFamily.poppinsBold,
          fontSize: 9,
          color: statusColor,
        ),
      ),
    );
  }

  // Notice Rules
  Widget _buildNoticeRules() {
    return Consumer<ExitProvider>(
      builder: (context, provider, child) {
        final isBusy = provider.isSettingsLoading || provider.isSettingsSaving;

        final labelStyle = TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 12,
          color: textGrey,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.025),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Notice period
                Text('Notice period (days)', style: labelStyle),
                const SizedBox(height: 9),
                CommonTextField(
                  controller: _noticePeriodController,
                  hintText: 'Enter notice period',
                  textInputType: TextInputType.number,
                  fontSize: 14,
                  borderRadius: 12,
                ),

                const SizedBox(height: 10),

                // Login allowed days
                Text('Login allowed after last day (days)', style: labelStyle),
                const SizedBox(height: 9),
                CommonTextField(
                  controller: _loginAllowedController,
                  hintText: 'Enter allowed days',
                  textInputType: TextInputType.number,
                  fontSize: 14,
                  borderRadius: 12,
                ),

                const SizedBox(height: 16),

                // Save Button
                GestureDetector(
                  onTap: isBusy ? null : _saveNoticeRules,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isBusy
                            ? [
                                primary.withValues(alpha: 0.6),
                                const Color(0xFF17584F).withValues(alpha: 0.6),
                              ]
                            : [primary, const Color(0xFF17584F)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.16),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      provider.isSettingsSaving ? 'Saving...' : 'Save',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                if (provider.settingsError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    provider.settingsError!,
                    style: const TextStyle(
                      fontFamily: FontFamily.poppinsRegular,
                      fontSize: 11,
                      color: Colors.red,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showStartExitDialog() async {
    final employeeProvider = context.read<EmployeeProvider>();

    // Load employees if they are not already available.
    if (employeeProvider.employeeResponse?.data == null ||
        employeeProvider.employeeResponse!.data!.isEmpty) {
      await employeeProvider.getEmployees();
    }

    if (!mounted) return;

    final items = (employeeProvider.employeeResponse?.data ?? [])
        .where((employee) => employee.id != null && employee.id!.isNotEmpty)
        .map(
          (employee) => DropdownMenuItem<String>(
            value: employee.id!,
            child: Text(
              '${employee.user?.name ?? 'Unknown Employee'} '
              '(${employee.employeeCode ?? '-'})',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 14,
                color: AppColors.textDark,
              ),
            ),
          ),
        )
        .toList();

    if (items.isEmpty) {
      _showMessage('No employees found.');
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _StartExitDialog(items: items, onMessage: _showMessage),
    );

    if (!mounted || result != true) return;

    _showMessage('Exit started successfully.');
    await context.read<ExitProvider>().fetchExits();
  }

  // today
  void _showExitDetailsDialog(ExitModel exit) {
    context.read<ExitProvider>().fetchExitTasks(exit.employeeId);
    context.read<ExitProvider>().fetchFullFinal(exit.employeeId);

    showDialog(
      context: context,
      builder: (_) => AppDialogShell(
        title: '${exit.name}: exit',
        maxWidth: 850,
        child: Consumer<ExitProvider>(
          builder: (_, provider, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (provider.fullFinalWarning != null) ...[
                _buildWarning(provider.fullFinalWarning!),
                const SizedBox(height: 14),
              ],
              Text(
                'Exit checklist',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 13,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 10),
              if (provider.isExitTasksLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: AppLoader(size: 65, rippleCount: 3),
                  ),
                )
              else if (provider.exitTasksError != null) ...[
                Text(provider.exitTasksError!),
                TextButton(
                  onPressed: () => provider.fetchExitTasks(exit.employeeId),
                  child: const Text('Retry'),
                ),
              ] else if (provider.exitTasks.isEmpty)
                const Text('No checklist tasks found')
              else ...[
                if (provider.updateTaskError != null)
                  Text(provider.updateTaskError!),
                ...provider.exitTasks.map(
                  (t) => _buildTaskCard(t, provider, exit.employeeId),
                ),
              ],
              if (provider.fullFinal != null) ...[
                const SizedBox(height: 18),
                FullFinalSection(
                  key: ValueKey(
                    exit.employeeId,
                  ), // keeps typed values on refresh
                  data: provider.fullFinal!,
                  isSaving: provider.savingEmployeeId == exit.employeeId,
                  isLocking: provider.lockingEmployeeId == exit.employeeId,
                  errorText: provider.lockError,
                  onLock: () => _confirmLockFullFinal(exit),
                  onSave: (inputs) async {
                    final success = await provider.saveFullFinal(
                      exit.employeeId,
                      inputs,
                    );
                    if (mounted && success) _showMessage('Changes saved.');
                  },
                  isDownloading:
                      provider.downloadingEmployeeId == exit.employeeId,
                  onDownload: () async {
                    final error = await provider.downloadFullFinalPdf(
                      exit.employeeId,
                    );
                    if (mounted && error != null) _showMessage(error);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWarning(String message) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFFFE9DC),
          border: Border(left: BorderSide(color: Color(0xFFEE9B5F), width: 3)),
        ),
        child: Text(
          message,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 12,
            color: Color(0xFF6B3A1E),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard(
    ExitTaskModel task,
    ExitProvider provider,
    String employeeId,
  ) {
    final isDone = task.status == 'DONE';
    final isWaived = task.status == 'WAIVED';

    void update(String status) => provider.updateExitTaskStatus(
      employeeId: employeeId,
      taskId: task.id,
      status: status,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 12,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Owner: ${task.owner}   Due: ${_formatExitDate(task.dueDate)}',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 10,
                        color: textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _buildTaskStatus(isDone, isWaived: isWaived),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (provider.updatingTaskId == task.id)
                SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: primary,
                  ),
                )
              else if (isDone || isWaived)
                _taskButton('Reopen', onTap: () => update('OPEN'))
              else ...[
                _taskButton('Done', onTap: () => update('DONE')),
                const SizedBox(width: 7),
                _taskButton('Waive', onTap: () => update('WAIVED')),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTaskStatus(bool isDone, {bool isWaived = false}) {
    final Color bgColor;
    final Color textColor;
    final String label;

    if (isWaived) {
      bgColor = const Color(0xFFFFEEEE); // light red background
      textColor = const Color(0xFFC44444); // red text
      label = 'WAIVED';
    } else if (isDone) {
      bgColor = const Color(0xFFE7F5EE);
      textColor = const Color(0xFF31815E);
      label = 'DONE';
    } else {
      bgColor = const Color(0xFFFFF1DF);
      textColor = const Color(0xFFAD7019);
      label = 'OPEN';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: FontFamily.poppinsBold,
          fontSize: 9,
          color: textColor,
        ),
      ),
    );
  }

  Widget _taskButton(String title, {required VoidCallback onTap}) {
    final isReopen = title == 'Reopen';
    final isWaive = title == 'Waive';

    final Color buttonColor;
    final Color foregroundColor;
    final Color borderColor;
    final IconData icon;

    if (isReopen) {
      buttonColor = const Color(0xFFF0F6F5);
      foregroundColor = const Color(0xFF287568);
      borderColor = const Color(0xFFCFE3DE);
      icon = Icons.refresh_rounded;
    } else if (isWaive) {
      buttonColor = const Color(0xFFFFF8ED);
      foregroundColor = const Color(0xFFAD7019);
      borderColor = const Color(0xFFF0DFC0);
      icon = Icons.remove_circle_outline_rounded;
    } else {
      buttonColor = primary;
      foregroundColor = Colors.white;
      borderColor = primary;
      icon = Icons.check_rounded;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: buttonColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: foregroundColor),
              const SizedBox(width: 4),
              Text(
                title,
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 10,
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartExitDialog extends StatefulWidget {
  const _StartExitDialog({required this.items, required this.onMessage});

  final List<DropdownMenuItem<String>> items;
  final void Function(String) onMessage;

  @override
  State<_StartExitDialog> createState() => _StartExitDialogState();
}
class _StartExitDialogState extends State<_StartExitDialog> {
  static const Map<String, String> _exitTypes = {
    'RESIGNATION': 'Resignation',
    'TERMINATION': 'Termination',
  };

  final _formKey = GlobalKey<FormState>();
  final _remarkController = TextEditingController();
  final _dateController = TextEditingController();

  String? _employeeId;
  String _exitType = 'RESIGNATION';
  String? _reasonId;
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ExitProvider>().fetchExitReasons();
      }
    });
  }

  @override
  void dispose() {
    _remarkController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(
          context,
        ).copyWith(colorScheme: ColorScheme.light(primary: AppColors.appColor)),
        child: child!,
      ),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _date = picked;
      _dateController.text =
          '${picked.day.toString().padLeft(2, '0')}/'
          '${picked.month.toString().padLeft(2, '0')}/'
          '${picked.year}';
    });
  }

  Future<void> _submit() async {
    final provider = context.read<ExitProvider>();

    if (_employeeId == null) {
      widget.onMessage('Please select an employee.');
      return;
    }

    final selected = provider.exitReasons
        .where((r) => r.id == _reasonId)
        .firstOrNull;

    if (selected == null || selected.exitType != _exitType) {
      widget.onMessage('Please select an exit reason.');
      return;
    }

    if (_date == null) {
      widget.onMessage('Please select last working day.');
      return;
    }

    FocusScope.of(context).unfocus();

    final success = await provider.startExit(
      ExitStartModel(
        employeeId: _employeeId!,
        lastWorkingDay: _date!,
        reason: selected.name,
        exitType: _exitType,
        exitReasonId: selected.id,
        remark: _remarkController.text.trim(),
      ),
    );

    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
    } else {
      widget.onMessage(provider.startExitError ?? 'Unable to start exit.');
    }
  }

  Widget _dropdown({
    Key? key,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?>? onChanged,
    String hint = 'Select',
  }) {
    return DropdownButtonFormField<String>(
      key: key,
      initialValue: value,
      isExpanded: true,
      hint: Text(
        hint,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontFamily: 'Inter_Regular', fontSize: 14),
      ),
      icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textGrey),
      items: items,
      onChanged: onChanged,
      decoration: appDialogFieldDecoration(),
    );
  }

  DropdownMenuItem<String> _item(String value, String label) {
    return DropdownMenuItem<String>(
      value: value,
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter_Regular',
          fontSize: 14,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _labelled(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [AppDialogLabel(label), const SizedBox(height: 4), child],
    );
  }
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExitProvider>();
    final busy = provider.isStartingExit;

    final reasons = provider.exitReasons
        .where((r) => r.exitType == _exitType)
        .toList();

    return PopScope(
      canPop: !busy,
      child: AppDialogShell(
        title: 'Add exit request',
        showClose: false,
        maxWidth: 540,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _labelled(
                  'Employee',
                  _dropdown(
                    value: _employeeId,
                    items: widget.items,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => _employeeId = v),
                  ),
                ),

                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _labelled(
                        'Exit type',
                        _dropdown(
                          value: _exitType,
                          items: _exitTypes.entries
                              .map((e) => _item(e.key, e.value))
                              .toList(),
                          onChanged: busy
                              ? null
                              : (v) {
                                  if (v == null || v == _exitType) return;

                                  setState(() {
                                    _exitType = v;
                                    _reasonId = null;
                                  });
                                },
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: _labelled(
                        'Exit reason',
                        _dropdown(
                          key: ValueKey(_exitType),
                          value: reasons.any((r) => r.id == _reasonId)
                              ? _reasonId
                              : null,
                          hint: provider.isExitReasonsLoading
                              ? 'Loading...'
                              : 'Select',
                          items: reasons
                              .map((r) => _item(r.id, r.name))
                              .toList(),
                          onChanged: busy
                              ? null
                              : (v) => setState(() => _reasonId = v),
                        ),
                      ),
                    ),
                  ],
                ),

                if (provider.exitReasonsError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    provider.exitReasonsError!,
                    style: const TextStyle(fontSize: 12, color: Colors.red),
                  ),
                ],

                const SizedBox(height: 14),

                _labelled(
                  'Last working day',
                  CommonTextField(
                    controller: _dateController,
                    hintText: 'dd/mm/yyyy',
                    readOnly: true,
                    showCursor: false,
                    onTap: busy ? null : _pickDate,
                    suffix: Icon(
                      Icons.calendar_today_outlined,
                      size: 17,
                      color: AppColors.textDark,
                    ),
                    fontSize: 15,
                    borderRadius: 13,
                  ),
                ),

                const SizedBox(height: 14),

                _labelled(
                  'Remark',
                  CommonTextField(
                    controller: _remarkController,
                    hintText: 'Enter remark',
                    readOnly: busy,
                    fontSize: 15,
                    borderRadius: 13,
                    textInputType: TextInputType.multiline,
                  ),
                ),

                const SizedBox(height: 14),

                AppDialogActions(
                  primaryLabel: 'Start',
                  cancelLabel: 'Cancel',
                  busy: busy,
                  onCancel: busy ? null : () => Navigator.pop(context, false),
                  onPrimary: busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FullFinalSection extends StatefulWidget {
  const FullFinalSection({
    super.key,
    required this.data,
    required this.onSave,
    required this.onLock,
    required this.onDownload,
    this.isDownloading = false,

    this.isSaving = false,
    this.isLocking = false,
    this.errorText,
  });

  final FullFinalModel data;
  final ValueChanged<Map<String, dynamic>> onSave;
  final VoidCallback onLock;
  final VoidCallback onDownload;
  final bool isDownloading;
  final bool isSaving;
  final bool isLocking;
  final String? errorText;

  @override
  State<FullFinalSection> createState() => _FullFinalSectionState();
}
class _FullFinalSectionState extends State<FullFinalSection> {
  static const _border = Color(0xFFE5ECEA);

  final _days = TextEditingController();
  final _leave = TextEditingController();
  final _notice = TextEditingController();
  final _tds = TextEditingController();
  final _label = TextEditingController();
  final _amount = TextEditingController();

  String? _localError;

  @override
  void initState() {
    super.initState();
    _fill();
  }

  @override
  void didUpdateWidget(FullFinalSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Refill only when the server values change, so typing is not lost
    if (_signature(oldWidget.data) != _signature(widget.data)) {
      _fill();
      _localError = null;
    }
  }

  @override
  void dispose() {
    for (final c in [_days, _leave, _notice, _tds, _label, _amount]) {
      c.dispose();
    }
    super.dispose();
  }

  String _signature(FullFinalModel d) => [
    d.daysWorked,
    d.leaveEncashDays,
    d.noticeShortfallDays,
    d.tds,
    ...d.other.map((e) => '${e.label}:${e.amount}'),
  ].join('|');

  // 5.0 -> 5
  static num _compact(double v) => v == v.roundToDouble() ? v.toInt() : v;

  void _fill() {
    final d = widget.data;
    _days.text = '${d.daysWorked}';
    _leave.text = '${_compact(d.leaveEncashDays)}';
    _notice.text = '${_compact(d.noticeShortfallDays)}';
    _tds.text = '${_compact(d.tds)}';
    _label.text = d.other.isEmpty ? '' : d.other.first.label;
    _amount.text = d.other.isEmpty ? '' : '${_compact(d.other.first.amount)}';
  }

  bool get _isChanged {
    final d = widget.data;
    final first = d.other.isEmpty ? null : d.other.first;

    return int.tryParse(_days.text.trim()) != d.daysWorked ||
        double.tryParse(_leave.text.trim()) != d.leaveEncashDays ||
        double.tryParse(_notice.text.trim()) != d.noticeShortfallDays ||
        double.tryParse(_tds.text.trim()) != d.tds ||
        _label.text.trim() != (first?.label.trim() ?? '') ||
        double.tryParse(_amount.text.trim()) != first?.amount;
  }

  void _save() {
    final days = int.tryParse(_days.text.trim());
    final leave = double.tryParse(_leave.text.trim());
    final notice = double.tryParse(_notice.text.trim());
    final tds = double.tryParse(_tds.text.trim());
    final label = _label.text.trim();
    final amountText = _amount.text.trim();
    final amount = double.tryParse(amountText);
    final hasOther = label.isNotEmpty || amountText.isNotEmpty;

    String? error;
    if (days == null || days < 0 || days > 31) {
      error = 'Days worked must be from 0 to 31.';
    } else if (leave == null || leave < 0 || notice == null || notice < 0) {
      error = 'Enter valid leave and notice days.';
    } else if (tds == null || tds < 0) {
      error = 'Enter a valid TDS amount.';
    } else if (hasOther && (label.isEmpty || amount == null)) {
      error = 'Enter both the other line label and amount.';
    }

    setState(() => _localError = error);
    if (error != null) return;

    FocusScope.of(context).unfocus();

    widget.onSave({
      'daysWorked': days,
      'leaveEncashDays': _compact(leave!),
      'noticeShortfallDays': _compact(notice!),
      'tds': _compact(tds!),
      'other': [
        if (hasOther) {'label': label, 'amount': _compact(amount!)},
        // Keep any extra lines that this form does not show
        ...widget.data.other
            .skip(1)
            .map((e) => {'label': e.label, 'amount': _compact(e.amount)}),
      ],
    });
  }

  void _lock() {
    if (_isChanged) {
      setState(() => _localError = 'Save your changes before locking.');
      return;
    }
    setState(() => _localError = null);
    widget.onLock();
  }

  // Indian digit grouping: 1,23,456
  static String _money(double value) {
    final parts = _compact(value.abs()) is int
        ? [value.abs().toStringAsFixed(0)]
        : value.abs().toStringAsFixed(2).split('.');
    var whole = parts.first;

    if (whole.length > 3) {
      final head = whole
          .substring(0, whole.length - 3)
          .replaceAllMapped(RegExp(r'\B(?=(\d{2})+$)'), (_) => ',');
      whole = '$head,${whole.substring(whole.length - 3)}';
    }

    final decimals = parts.length > 1 ? '.${parts[1]}' : '';
    return '${value < 0 ? '-' : ''}₹$whole$decimals';
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool isText = false,
    bool signed = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDialogLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: widget.isSaving || widget.isLocking,
          keyboardType: isText
              ? TextInputType.text
              : TextInputType.numberWithOptions(decimal: true, signed: signed),
          style: TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 13,
            color: AppColors.textDark,
          ),
          decoration: appDialogFieldDecoration(),
        ),
      ],
    );
  }

  Widget _fieldRow(Widget left, Widget right) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: left),
          const SizedBox(width: 10),
          Expanded(child: right),
        ],
      ),
    );
  }

  Widget _amountRow(String label, double amount, {bool bold = false}) {
    final style = TextStyle(
      fontFamily: bold ? FontFamily.poppinsSemiBold : FontFamily.poppinsRegular,
      fontSize: 12,
      color: AppColors.textDark,
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 8),
          Text(_money(amount), style: style),
        ],
      ),
    );
  }

  Widget _button(String title, VoidCallback? onTap, {bool filled = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: filled ? AppColors.appColor : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: filled ? AppColors.appColor : _border),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            fontSize: 12,
            color: filled ? Colors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isDraft = data.status == 'DRAFT';
    final busy = widget.isSaving || widget.isLocking;
    final error = _localError ?? widget.errorText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Full & final',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 13,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        if (isDraft) ...[
          _fieldRow(
            _field('Days worked in last month', _days),
            _field('Leave days to encash', _leave),
          ),
          _fieldRow(
            _field('Notice days short', _notice),
            _field('TDS on this settlement (₹)', _tds),
          ),
          _fieldRow(
            _field('Other line (label)', _label, isText: true),
            _field('Other amount (+ pays, - recovers)', _amount, signed: true),
          ),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
          ),
          child: Column(
            children: [
              for (final line in data.lines) ...[
                _amountRow(line.label, line.amount),
                const Divider(height: 1, color: _border),
              ],
              _amountRow('Net payable', data.netPayable, bold: true),
            ],
          ),
        ),
        if (isDraft && data.blockers.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9DC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              data.blockers.join(' · '),
              style: const TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 11,
                color: Color(0xFF6B3A1E),
              ),
            ),
          ),
        ],
        if (isDraft && error != null) ...[
          const SizedBox(height: 10),
          Text(error, style: const TextStyle(fontSize: 11, color: Colors.red)),
        ],
        const SizedBox(height: 12),
        if (isDraft)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _button(
                widget.isSaving ? 'Saving...' : 'Save changes',
                busy ? null : _save,
              ),
              _button(
                widget.isLocking ? 'Locking...' : 'Lock full & final',
                busy ? null : _lock,
                filled: true,
              ),
            ],
          )
        else
          _button(
            widget.isDownloading ? 'Downloading...' : 'Download statement',
            widget.isDownloading ? null : widget.onDownload,
            filled: true,
          ),
      ],
    );
  }
}

class ExitReasonsTab extends StatefulWidget {
  const ExitReasonsTab({super.key});

  @override
  State<ExitReasonsTab> createState() => _ExitReasonsTabState();
}
class _ExitReasonsTabState extends State<ExitReasonsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ExitProvider>().fetchExitReasons();
    });
  }

  static const _border = Color(0xFFE5ECEA);
  static const _types = {
    'RESIGNATION': 'Resignation',
    'TERMINATION': 'Termination',
  };

  TextStyle _style(double size, {Color? color, bool bold = false}) => TextStyle(
    fontFamily: bold ? FontFamily.poppinsSemiBold : FontFamily.poppinsRegular,
    fontSize: size,
    color: color ?? AppColors.textDark,
  );

  Widget _button(String title, VoidCallback onTap, {bool filled = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: filled ? AppColors.appColor : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: filled ? AppColors.appColor : _border),
        ),
        child: Text(
          title,
          style: _style(12, bold: true, color: filled ? Colors.white : null),
        ),
      ),
    );
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.appColor),
    );
  }

  Future<void> _openForm([ExitReason? reason]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReasonDialog(reason: reason),
    );
    if (saved == true && mounted) _snack(context, 'Exit reason saved.');
  }

  Future<void> _delete(ExitReason reason) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialogShell(
        title: 'Delete exit reason',
        showClose: false,
        maxWidth: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Delete "${reason.name}"?', style: _style(13)),
            const SizedBox(height: 16),
            AppDialogActions(
              primaryLabel: 'Delete',
              cancelLabel: 'Cancel',
              busy: false,
              onCancel: () => Navigator.pop(dialogContext, false),
              onPrimary: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    final error = await context.read<ExitProvider>().deleteExitReason(
      reason.id,
    );
    if (mounted) _snack(context, error ?? 'Exit reason deleted.');
  }

  // 25/12/2026, 14:40
  String _date(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return '-';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}, '
        '${two(date.hour)}:${two(date.minute)}';
  }

  Widget _card(ExitReason reason, int serialNo) {
    final grey = AppColors.textGrey;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$serialNo. ${reason.name}', style: _style(13, bold: true)),
          const SizedBox(height: 6),
          Text(
            'For: ${_types[reason.exitType] ?? reason.exitType}',
            style: _style(11),
          ),
          Text(
            'Description: ${reason.description.isEmpty ? '-' : reason.description}',
            style: _style(11),
          ),
          const SizedBox(height: 6),
          Text(
            'Action by ${reason.createdByName}',
            style: _style(10, color: grey),
          ),
          Text(
            'Action at ${_date(reason.actionAt)}',
            style: _style(10, color: grey),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _button('Edit', () => _openForm(reason)),
              const SizedBox(width: 8),
              _button('Delete', () => _delete(reason)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExitProvider>();
    final reasons = provider.exitReasons;

    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: provider.fetchExitReasons,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: _button('+ Add exit reason', _openForm, filled: true),
          ),
          const SizedBox(height: 12),
          if (provider.exitReasonsError != null)
            Text(
              provider.exitReasonsError!,
              style: _style(11, color: Colors.red),
            ),
          if (provider.isExitReasonsLoading && reasons.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (reasons.isEmpty)
            Center(child: Text('No exit reasons found', style: _style(12)))
          else
            for (var i = 0; i < reasons.length; i++) _card(reasons[i], i + 1),
        ],
      ),
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({this.reason});

  final ExitReason? reason;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}
class _ReasonDialogState extends State<_ReasonDialog> {
  final _formKey = GlobalKey<FormState>();

  late final _name = TextEditingController(text: widget.reason?.name);

  late final _description = TextEditingController(
    text: widget.reason?.description,
  );

  late String _type = _types.containsKey(widget.reason?.exitType)
      ? widget.reason!.exitType
      : 'RESIGNATION';

  bool _saving = false;
  String? _error;

  static const _types = {
    'RESIGNATION': 'Resignation',
    'TERMINATION': 'Termination',
  };

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await context.read<ExitProvider>().saveExitReason(
      id: widget.reason?.id,
      name: _name.text.trim(),
      exitType: _type,
      description: _description.text.trim(),
    );

    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  TextStyle _style(double size, {Color? color, bool bold = false}) => TextStyle(
    fontFamily: bold ? FontFamily.poppinsSemiBold : FontFamily.poppinsRegular,
    fontSize: size,
    color: color ?? AppColors.textDark,
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AppDialogShell(
        title: widget.reason == null ? 'Add exit reason' : 'Edit exit reason',
        showClose: false,
        maxWidth: 540,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppDialogLabel('Exit reason'),
                const SizedBox(height: 4),

                CommonTextField(
                  controller: _name,
                  hintText: 'Enter exit reason',
                  readOnly: _saving,
                  fontSize: 15,
                  borderRadius: 13,
                  textInputType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Exit reason is required.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                const AppDialogLabel('For'),
                const SizedBox(height: 4),

                DropdownButtonFormField<String>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: appDialogFieldDecoration(),
                  items: _types.entries.map((e) {
                    return DropdownMenuItem<String>(
                      value: e.key,
                      child: Text(e.value, style: _style(14)),
                    );
                  }).toList(),
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _type = value);
                          }
                        },
                ),

                const SizedBox(height: 14),

                const AppDialogLabel('Description'),
                const SizedBox(height: 4),

                CommonTextField(
                  controller: _description,
                  hintText: 'Enter description',
                  readOnly: _saving,
                  fontSize: 15,
                  borderRadius: 13,
                  textInputType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                ),

                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: _style(12, color: Colors.red)),
                ],

                const SizedBox(height: 14),

                AppDialogActions(
                  primaryLabel: 'Save',
                  cancelLabel: 'Cancel',
                  busy: _saving,
                  onCancel: _saving
                      ? null
                      : () => Navigator.pop(context, false),
                  onPrimary: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

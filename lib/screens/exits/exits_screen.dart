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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialogShell(
        title: 'Revert exit',
        showClose: false,
        maxWidth: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Revert the exit for ${exit.name}?',
              style: TextStyle(
                fontFamily: 'Inter_Regular',
                fontSize: 13,
                color: textDark,
              ),
            ),
            const SizedBox(height: 16),
            AppDialogActions(
              primaryLabel: 'Revert',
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialogShell(
        title: 'Rejoin employee',
        showClose: false,
        maxWidth: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rejoin ${exit.name}?',
              style: TextStyle(
                fontFamily: 'Inter_Regular',
                fontSize: 13,
                color: textDark,
              ),
            ),
            const SizedBox(height: 16),
            AppDialogActions(
              primaryLabel: 'Rejoin',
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

    final success = await provider.rejoinEmployee(exit.employeeId);

    if (!mounted) return;

    _showMessage(
      success
          ? 'Employee rejoined successfully.'
          : (provider.rejoinError ?? 'Unable to rejoin employee.'),
    );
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
                      _buildNoticeRules(),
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

        // Keep your existing properties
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
          Tab(text: 'On notice / exited'),
          Tab(text: 'Resignations'),
          Tab(text: 'Notice rules'),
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

        final filtered = provider.exits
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
                _buildCardButton(
                  'Add exit request ',
                  filled: true,
                  icon: Icons.add,
                  onTap: _showStartExitDialog,
                ),
                const SizedBox(height: 12),

                _buildStateFilter(provider.exits),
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
                      'No ${_exitStates[_selectedState]!.toLowerCase()} records',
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
                  context.read<ExitProvider>().revertingEmployeeId == exit.employeeId
                      ? 'Reverting...'
                      : 'Revert exit',
                  onTap: () => _confirmRevertExit(exit),
                ),
              ],
              if (exit.state == 'EXITED') ...[
                const SizedBox(width: 8),
                _buildCardButton(
                  context.read<ExitProvider>().rejoiningEmployeeId == exit.employeeId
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: filled ? primary : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: filled ? primary : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: filled ? Colors.white : textDark,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Inter_SemiBold',
                fontSize: 12,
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
                  onTap: () => provider.fetchResignations(),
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
          onRefresh: () => provider.fetchResignations(),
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
                    child: AppLoader(
                      size: 65,
                      rippleCount: 3,
                    ),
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
              else
                ...[
                  if (provider.updateTaskError != null)
                    Text(provider.updateTaskError!),
                  ...provider.exitTasks.map(
                        (t) => _buildTaskCard(t, provider, exit.employeeId),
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
      bgColor = const Color(0xFFFFEEEE);   // light red background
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
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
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
  Widget _taskButton(
    String title, {
    required VoidCallback onTap,
  }) {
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
      if (mounted) context.read<ExitProvider>().fetchExitReasons();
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
    final remark = _remarkController.text.trim();
    final selected = provider.exitReasons
        .where((r) => r.id == _reasonId)
        .firstOrNull;

    if (_employeeId == null) {
      widget.onMessage('Please select an employee.');
      return;
    }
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
        remark: remark,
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
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: AppColors.textGrey,
      ),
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
      children: [AppDialogLabel(label), const SizedBox(height: 8), child],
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
            const SizedBox(height: 16),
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
                          _reasonId = null; // belongs to the old type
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
                      // A new key clears the shown value when the type changes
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
              const SizedBox(height: 6),
              Text(
                provider.exitReasonsError!,
                style: const TextStyle(fontSize: 11, color: Colors.red),
              ),
            ],
            const SizedBox(height: 16),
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
                fontSize: 14,
                borderRadius: 12,
              ),
            ),
            const SizedBox(height: 16),
            _labelled(
              'Remark',
              CommonTextField(
                controller: _remarkController,
                hintText: 'Enter remark',
                readOnly: busy,
                fontSize: 14,
                borderRadius: 12,
              ),
            ),
            const SizedBox(height: 16),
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
    );
  }
}

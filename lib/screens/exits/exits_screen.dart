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
        labelStyle: const TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 12,
        ),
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
                Icon(Icons.error_outline_rounded, size: 35, color: textGrey),
                const SizedBox(height: 10),
                Text(
                  provider.errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 12,
                    color: textGrey,
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: provider.fetchExits,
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
          onRefresh: provider.fetchExits,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: _showStartExitDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, color: Colors.white, size: 17),
                        SizedBox(width: 6),
                        Text(
                          'Start an exit',
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsSemiBold,
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                if (provider.exits.isEmpty)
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
                          Icons.people_outline_rounded,
                          size: 38,
                          color: textGrey,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No exit records found',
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
                  ...provider.exits.map(
                    (exit) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildEmployeeCard(exit),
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
  Widget _buildEmployeeCard(ExitModel exit) {
    final completedTasks = (exit.tasksTotal - exit.tasksOpen).clamp(
      0,
      exit.tasksTotal,
    );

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exit.name,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 13,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${exit.employeeCode} · ${exit.designation}',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 10,
                        color: textGrey,
                      ),
                    ),
                  ],
                ),
              ),

              GestureDetector(
                onTap: () => _showExitDetailsDialog(exit),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Text(
                    'Open',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      fontSize: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          Divider(color: border, height: 1),
          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildInfo(
                  Icons.calendar_today_outlined,
                  'Last day',
                  _formatExitDate(exit.lastWorkingDay),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildInfo(
                  Icons.checklist_rounded,
                  'Checklist',
                  '$completedTasks/${exit.tasksTotal} done',
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildInfo(
                  Icons.account_balance_wallet_outlined,
                  'Full & final',
                  exit.fnfNet == null
                      ? (exit.fnfStatus ?? '-')
                      : exit.fnfNet!.toStringAsFixed(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildInfo(
                  Icons.info_outline_rounded,
                  'Status',
                  exit.status,
                  isStatus: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Employee Status Badge
  Widget _buildStatus(String status) {
    final isNotice = status == 'NOTICE_PERIOD';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isNotice ? const Color(0xFFFFF3DF) : const Color(0xFFE8F5F2),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: isNotice ? const Color(0xFFF3D9A9) : const Color(0xFFB9DED4),
        ),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: TextStyle(
          fontFamily: FontFamily.poppinsBold,
          fontSize: 9,
          color: isNotice ? const Color(0xFFAD7019) : primary,
        ),
      ),
    );
  }

  // Employee Information
  Widget _buildInfo(
    IconData icon,
    String label,
    String value, {
    bool isStatus = false,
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
        if (isStatus)
          _buildStatus(value)
        else
          Text(
            value,
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 12,
              color: textDark,
            ),
          ),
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
                Text(
                  'Approve or reject a resignation from Approvals. '
                  'After approval you can shorten (early release) '
                  'or extend the last day here.',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 12,
                    color: textDark,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 16),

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
  final _reasonController = TextEditingController();
  final _dateController = TextEditingController();

  String? _employeeId;
  DateTime? _date;

  @override
  void dispose() {
    _reasonController.dispose();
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
    final reason = _reasonController.text.trim();

    if (_employeeId == null) {
      widget.onMessage('Please select an employee.');
      return;
    }
    if (_date == null) {
      widget.onMessage('Please select last working day.');
      return;
    }
    if (reason.isEmpty) {
      widget.onMessage('Please enter a reason.');
      return;
    }

    FocusScope.of(context).unfocus();
    final provider = context.read<ExitProvider>();

    final success = await provider.startExit(
      employeeId: _employeeId!,
      lastWorkingDay: _date!,
      reason: reason,
    );

    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
    } else {
      widget.onMessage(provider.startExitError ?? 'Unable to start exit.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<ExitProvider>().isStartingExit;

    return PopScope(
      canPop: !busy,
      child: AppDialogShell(
        title: 'Start an exit',
        showClose: false,
        maxWidth: 540,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppDialogLabel('Employee'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _employeeId,
              isExpanded: true,
              hint: const Text(
                'Select',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  fontSize: 14,
                ),
              ),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textGrey,
              ),
              items: widget.items,
              onChanged: busy
                  ? null
                  : (value) => setState(() => _employeeId = value),
              decoration: appDialogFieldDecoration(),
            ),
            const SizedBox(height: 16),
            const AppDialogLabel('Last working day'),
            const SizedBox(height: 8),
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
            const SizedBox(height: 16),
            const AppDialogLabel('Reason'),
            const SizedBox(height: 8),
            CommonTextField(
              controller: _reasonController,
              hintText: 'Enter reason',
              readOnly: busy,
              fontSize: 14,
              borderRadius: 12,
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

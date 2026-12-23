import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/exits/provider/exit_provider.dart';

import '../../core/widgets/app_loader.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../data/models/exit_model.dart';
import '../../data/models/resignation_model.dart';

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

    try {
      final parsed = DateTime.parse(date);
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
    } catch (_) {
      return date;
    }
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
              builder: (_, showLoader, __) => showLoader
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
          fontFamily: 'Inter_Medium',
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
                    fontFamily: 'Inter_Regular',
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
                        fontFamily: 'Inter_SemiBold',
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
                  onTap: () {
                    _showMessage('Start an exit');
                  },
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
                            fontFamily: 'Inter_SemiBold',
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
                            fontFamily: 'Inter_SemiBold',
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
                        fontFamily: 'Inter_SemiBold',
                        fontSize: 13,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${exit.employeeCode} · ${exit.designation}',
                      style: TextStyle(
                        fontFamily: 'Inter_Regular',
                        fontSize: 10,
                        color: textGrey,
                      ),
                    ),
                  ],
                ),
              ),

              GestureDetector(
                onTap: () {
                  _showMessage('Open exit details: ${exit.employeeId}');
                },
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
                      fontFamily: 'Inter_SemiBold',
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
          fontFamily: 'Inter_Bold',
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
                  fontFamily: 'Inter_Regular',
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
              fontFamily: 'Inter_SemiBold',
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
                    fontFamily: 'Inter_Regular',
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
                        fontFamily: 'Inter_SemiBold',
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
                    fontFamily: 'Inter_Regular',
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
                            fontFamily: 'Inter_SemiBold',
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
                        fontFamily: 'Inter_SemiBold',
                        fontSize: 12,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      resignation.employeeCode,
                      style: TextStyle(
                        fontFamily: 'Inter_Regular',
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
                              fontFamily: 'Inter_Medium',
                              fontSize: 11,
                              color: textGrey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatExitDate(resignation.proposedLastDay),
                            style: TextStyle(
                              fontFamily: 'Inter_SemiBold',
                              fontSize: 12,
                              color: textDark,
                            ),
                          ),
                          Text(
                            '${resignation.noticeDays} days notice',
                            style: TextStyle(
                              fontFamily: 'Inter_Regular',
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
          fontFamily: 'Inter_Bold',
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 550;

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildRuleField(
                              label: 'Notice period (days)',
                              controller: _noticePeriodController,
                              hint: 'Enter notice period',
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildRuleField(
                              label: 'Login allowed after last day (days)',
                              controller: _loginAllowedController,
                              hint: 'Enter allowed days',
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _buildRuleField(
                          label: 'Notice period (days)',
                          controller: _noticePeriodController,
                          hint: 'Enter notice period',
                        ),
                        const SizedBox(height: 10),
                        _buildRuleField(
                          label: 'Login allowed after last day (days)',
                          controller: _loginAllowedController,
                          hint: 'Enter allowed days',
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 10),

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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          provider.isSettingsSaving ? 'Saving...' : 'Save',
                          style: const TextStyle(
                            fontFamily: 'Inter_SemiBold',
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (provider.settingsError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    provider.settingsError!,
                    style: const TextStyle(
                      fontFamily: 'Inter_Regular',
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

  // Notice Rule Input Field
  Widget _buildRuleField({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter_SemiBold',
            fontSize: 12,
            color: textGrey,
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(
            fontFamily: 'Inter_Regular',
            fontSize: 14,
            color: textDark,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 12,
              color: textGrey.withValues(alpha: 0.65),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primary, width: 1.3),
            ),
          ),
        ),
      ],
    );
  }
}

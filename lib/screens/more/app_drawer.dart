import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/app/routes.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/screens/approvals/approvals_screen.dart';
import 'package:trackora/screens/approvals/providers/approval_provider.dart';
import 'package:trackora/screens/CRM/crm_screen.dart';
import 'package:trackora/screens/Department/Provider/Department_provider.dart';
import 'package:trackora/screens/Department/Department_view.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';
import 'package:trackora/screens/Employee/Employee_view.dart';
import 'package:trackora/screens/home/providers/home_provider.dart';
import 'package:trackora/screens/leave/leave_screen.dart';
import 'package:trackora/screens/Setting/Provider/Setting_Provider.dart';
import 'package:trackora/screens/Setting/SettingView.dart';
import 'package:trackora/screens/notifications/providers/notification_provider.dart';
import 'package:trackora/screens/thoughts/daily_thoughts_screen.dart';

import '../../core/constants/api_constants.dart';
import '../../core/constants/api_service.dart';
import '../Earnings/earnings_screen.dart';
import '../company_setting/company_setting_view.dart';
import '../documents/documents_Screen.dart';
import '../exits/exits_screen.dart';
import '../helpdesk/helpdesk_screen.dart';
import '../my_team/my_team_screen.dart';
import '../org_chart/org_chart_screen.dart';
import '../salary/salary_screen.dart';
import '../who_is_away/who_is_away_screen.dart';
import 'package:trackora/core/constants/App_Font.dart';

class AppDrawer extends StatelessWidget {
  final VoidCallback? onChildScreenClosed;

  const AppDrawer({super.key, this.onChildScreenClosed});

  Map<String, dynamic> _loginData() {
    final raw = GetStorageData.readString(GetStorageData.loginData);

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }

    if (raw is Map<String, dynamic>) return raw;

    return {};
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'Are you sure you want to log out?',
      confirmLabel: 'Log out',
      confirmColor: const Color(0xFFD32F2F),
    );

    if (confirmed != true) return;

    final token =
        GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

    final refreshToken =
        GetStorageData.readString(GetStorageData.refreshToken)?.toString() ??
        '';

    if (token.isNotEmpty && refreshToken.isNotEmpty) {
      try {
        final response = await ApiService().postRequest(
          ApiConstants.logout,
          headers: {
            'Authorization': 'Bearer $token',
            'accept': 'application/json',
            'Content-Type': 'application/json',
          },
          data: {'refresh_token': refreshToken},
        );

        debugPrint('LOGOUT STATUS: ${response.statusCode}');
        debugPrint('LOGOUT BODY: ${response.data}');
      } catch (e) {
        debugPrint('LOGOUT API ERROR: $e');
      }
    }

    await GetStorageData.removeData(GetStorageData.token);
    await GetStorageData.removeData(GetStorageData.refreshToken);
    await GetStorageData.removeData(GetStorageData.loginData);
    await GetStorageData.removeData(GetStorageData.userId);
    await GetStorageData.removeData(GetStorageData.companyCode);
    await GetStorageData.removeData(GetStorageData.userType);

    if (!context.mounted) return;

    context.read<NotificationProvider>().reset();
    context.read<HomeProvider>().resetSession();

    if (!context.mounted) return;

    Fluttertoast.showToast(
      msg: 'Logged out successfully',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.appColor,
      textColor: Colors.white,
    );

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.loginScreen,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _loginData();

    final user = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : <String, dynamic>{};

    final tenant = data['tenant'] is Map
        ? Map<String, dynamic>.from(data['tenant'] as Map)
        : <String, dynamic>{};

    final name = user['name']?.toString() ?? 'User';
    final email = user['email']?.toString() ?? '';
    final company = tenant['name']?.toString() ?? '';
    final userRole = user['role']?.toString().toUpperCase() ?? '';

    final approvalCount = context.watch<ApprovalProvider>().inboxCount;
    final screenWidth = MediaQuery.sizeOf(context).width;

    // Mobile drawer uses 60% width.
    final drawerWidth = screenWidth >= 700 ? 265.0 : screenWidth * 0.60;

    return Drawer(
      width: drawerWidth,
      backgroundColor: const Color(0xFFF7F9F8),
      elevation: 0,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Premium profile header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 16, 10, 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.appColor,
                      AppColors.appColor.withValues(alpha: 0.82),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.appColor.withValues(alpha: 0.20),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      spacing: 5,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.75),
                              width: 1.5,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.white,
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'U',
                              style: TextStyle(
                                fontFamily: FontFamily.poppinsBold,
                                color: AppColors.appColor,
                                fontSize: 17,
                              ),
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: FontFamily.poppinsSemiBold,
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            if (email.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: FontFamily.poppinsRegular,
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    if (company.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.business_outlined,
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                company,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: FontFamily.poppinsMedium,
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 15,
                    decoration: BoxDecoration(
                      color: AppColors.appColor,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'WORKSPACE',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      color: AppColors.textGrey,
                      fontSize: 9.5,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 7),

            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    _DrawerTile(
                      icon: Icons.fact_check_outlined,
                      title: 'Approvals',
                      badgeCount: approvalCount,
                      onTap: () {
                        final approvals = context.read<ApprovalProvider>();
                        Navigator.pop(context);
                        approvals.loadCount();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ApprovalsScreen(),
                          ),
                        ).then((_) {
                          approvals.loadCount();
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.event_busy_outlined,
                      title: 'Who is Away',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WhoIsAwayScreen(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.account_tree_outlined,
                      title: 'Org Chart',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OrgChartScreen(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    if (userRole != 'USER')
                      _DrawerTile(
                        icon: Icons.exit_to_app_rounded,
                        title: 'Employee separation',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ExitsScreen(),
                            ),
                          ).then((_) => onChildScreenClosed?.call());
                        },
                      ),
                    _DrawerTile(
                      icon: Icons.groups_outlined,
                      title: 'My Team',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MyTeamScreen(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    if (userRole != 'USER')
                      _DrawerTile(
                      icon: Icons.business_rounded,
                      title: 'Department',
                      onTap: () {
                        Navigator.pop(context);
                        context.read<DepartmentProvider>().initializeDepartment();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DepartmentView(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.format_quote_rounded,
                      title: 'Daily Thoughts',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DailyThoughtsScreen(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.calendar_month_rounded,
                      title: 'Leave',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LeaveScreen(showBack: true),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),

                    if (userRole != 'USER')
                      _DrawerSubmenuTile(
                        icon: Icons.people_alt_outlined,
                        title: 'Employees',
                        items: [
                          _SubmenuItem(
                            icon: Icons.person_outline_rounded,
                            title: 'Employee Records',
                            onTap: () {
                              Navigator.pop(context);
                              context
                                  .read<EmployeeProvider>()
                                  .initializeEmployee();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EmployeeView(),
                                ),
                              ).then((_) => onChildScreenClosed?.call());
                            },
                          ),

                          _SubmenuItem(
                            icon: Icons.layers_rounded,
                            title: 'Bulk Operations',
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.pushNamed(
                                context,
                                AppRoutes.bulkOperations,
                              ).then((_) => onChildScreenClosed?.call());
                            },
                          ),
                          _SubmenuItem(
                            icon: Icons.folder_outlined,
                            title: 'Documents',
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DocumentsScreen(),
                                ),
                              ).then((_) => onChildScreenClosed?.call());
                            },
                          ),
                          _SubmenuItem(
                            icon: Icons.schedule_rounded,
                            title: 'Shifts',
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.pushNamed(
                                context,
                                AppRoutes.shift,
                              ).then((_) => onChildScreenClosed?.call());
                            },
                          ),
                          _SubmenuItem(
                            icon: Icons.tune_rounded,
                            title: 'Employee Fields',
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.pushNamed(
                                context,
                                AppRoutes.employeeField,
                              ).then((_) => onChildScreenClosed?.call());
                            },
                          ),
                        ],
                      ),

                    _DrawerTile(
                      icon: Icons.receipt_long_rounded,
                      title: 'Expenses',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.expenses,
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.payments_outlined,
                      title: 'Salary',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SalaryScreen(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    if (userRole == 'ADMIN' || userRole == 'HR')
                      _DrawerTile(
                        icon: Icons.account_balance_wallet_rounded,
                        title: 'Earnings',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => EarningsScreen()),
                          ).then((_) => onChildScreenClosed?.call());
                        },
                      ),
                    _DrawerTile(
                      icon: Icons.handshake_outlined,
                      title: 'CRM',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CrmScreen(
                              onChildScreenClosed: onChildScreenClosed,
                            ),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.forum_outlined,
                      title: 'Wall',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                          context,
                          AppRoutes.wall,
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.support_agent_rounded,
                      title: 'Helpdesk',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpdeskScreen(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                    if (userRole != 'USER')
                      _DrawerTile(
                        icon: Icons.inventory_2_outlined,
                        title: 'Assets',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(
                            context,
                            AppRoutes.assets,
                          ).then((_) => onChildScreenClosed?.call());
                        },
                      ),
                    _DrawerTile(
                      icon: Icons.business_outlined,
                      title: 'Company Setting',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CompanySettingView(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Premium logout and settings buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  // Settings Icon Button
                  Material(
                    color: AppColors.appColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () {
                        context.read<SettingProvider>().getMeApi();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SettingView(),
                          ),
                        ).then((_) => onChildScreenClosed?.call());
                      },
                      child: Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: AppColors.appColor.withValues(alpha: 0.20),
                          ),
                        ),
                        child: Icon(
                          Icons.settings_outlined,
                          color: AppColors.appColor,
                          size: 20,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Logout Button
                  Expanded(
                    child: Material(
                      color: const Color(0xFFFFF1F0),
                      borderRadius: BorderRadius.circular(13),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => _logout(context),
                        child: Container(
                          height: 45,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: const Color(0xFFF4D8D5)),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                color: Color(0xFFD64545),
                                size: 18,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Log out',
                                style: TextStyle(
                                  fontFamily: FontFamily.poppinsSemiBold,
                                  color: Color(0xFFD64545),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Premium animated drawer tile
class _DrawerTile extends StatefulWidget {
  const _DrawerTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  State<_DrawerTile> createState() => _DrawerTileState();
}

class _DrawerTileState extends State<_DrawerTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onTap,
            onHighlightChanged: (value) {
              if (mounted) setState(() => _pressed = value);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              height: 45,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: _pressed
                    ? AppColors.appColor.withValues(alpha: 0.07)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _pressed
                      ? AppColors.appColor.withValues(alpha: 0.12)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _pressed
                          ? AppColors.appColor
                          : AppColors.appColor.withValues(alpha: 0.085),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      widget.icon,
                      size: 18,
                      color: _pressed ? Colors.white : AppColors.appColor,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        color: AppColors.textDark,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  if (widget.badgeCount > 0)
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      height: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE34B4B),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        widget.badgeCount > 99 ? '99+' : '${widget.badgeCount}',
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          color: Colors.white,
                          fontSize: 9.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Submenu model
class _SubmenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SubmenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });
}

// Floating submenu tile
class _DrawerSubmenuTile extends StatefulWidget {
  const _DrawerSubmenuTile({
    required this.icon,
    required this.title,
    required this.items,
  });

  final IconData icon;
  final String title;
  final List<_SubmenuItem> items;

  @override
  State<_DrawerSubmenuTile> createState() => _DrawerSubmenuTileState();
}


class _DrawerSubmenuTileState extends State<_DrawerSubmenuTile> {
  final GlobalKey _tileKey = GlobalKey();

  bool _pressed = false;
  bool _isSubmenuOpen = false;

  Future<void> _showSubmenu(BuildContext context) async {
    if (_isSubmenuOpen) return;

    final tileContext = _tileKey.currentContext;
    if (tileContext == null) return;

    final RenderBox tileBox =
    tileContext.findRenderObject() as RenderBox;

    final RenderBox overlay =
    Navigator.of(context).overlay!.context.findRenderObject()
    as RenderBox;

    final Offset tilePosition = tileBox.localToGlobal(
      Offset.zero,
      ancestor: overlay,
    );

    final Size tileSize = tileBox.size;
    final Size overlaySize = overlay.size;

    const double menuWidth = 190;
    const double menuItemHeight = 45;
    const double horizontalMargin = 8;
    const double verticalMargin = 8;

    final double menuHeight =
        (widget.items.length * menuItemHeight) + 12;

    final double preferredLeft =
        tilePosition.dx + tileSize.width;

    final double left = preferredLeft.clamp(
      horizontalMargin,
      overlaySize.width - menuWidth - horizontalMargin,
    );

    final double right = overlaySize.width - left - menuWidth;

    final double tileCenter =
        tilePosition.dy + tileSize.height / 2;

    double top = tileCenter - menuHeight / 2;

    final double maxTop =
        overlaySize.height - menuHeight - verticalMargin;

    top = top.clamp(
      verticalMargin,
      maxTop < verticalMargin ? verticalMargin : maxTop,
    );

    final double bottom =
        overlaySize.height - top - menuHeight;

    if (!mounted) return;

    setState(() {
      _isSubmenuOpen = true;
    });

    final selected = await showMenu<int>(
      context: context,
      position: RelativeRect.fromLTRB(
        left,
        top,
        right,
        bottom,
      ),
      elevation: 12,
      color: Colors.white,
      constraints: const BoxConstraints(
        minWidth: menuWidth,
        maxWidth: menuWidth,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE7EEEB),
          width: 0.8,
        ),
      ),
      items: List.generate(widget.items.length, (index) {
        final item = widget.items[index];

        return PopupMenuItem<int>(
          value: index,
          height: menuItemHeight,
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 3,
          ),
          child: _SubmenuPopupItem(
            icon: item.icon,
            title: item.title,
            isFirst: index == 0,
          ),
        );
      }),
    );

    if (!mounted) return;

    setState(() {
      _isSubmenuOpen = false;
    });

    if (selected != null &&
        selected >= 0 &&
        selected < widget.items.length) {
      widget.items[selected].onTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isActive = _pressed || _isSubmenuOpen;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 2,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: _tileKey,
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showSubmenu(context),
          onHighlightChanged: (value) {
            if (mounted) {
              setState(() => _pressed = value);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            height: 45,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.appColor.withValues(alpha: 0.10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.appColor
                        : AppColors.appColor.withValues(alpha: 0.085),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    widget.icon,
                    size: 18,
                    color: isActive
                        ? Colors.white
                        : AppColors.appColor,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      color: isActive
                          ? AppColors.appColor
                          : AppColors.textDark,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: _isSubmenuOpen ? 0.25 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: isActive
                        ? AppColors.appColor
                        : AppColors.textGrey,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Floating submenu item
class _SubmenuPopupItem extends StatelessWidget {
  const _SubmenuPopupItem({
    required this.icon,
    required this.title,
    required this.isFirst,
  });

  final IconData icon;
  final String title;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.appColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.appColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: Colors.white),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 11,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

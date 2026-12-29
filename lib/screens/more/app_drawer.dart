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

    return Drawer(
      backgroundColor: AppColors.scaffoldBg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.appColor,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        color: Colors.white,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontFamily: FontFamily.poppinsSemiBold,
                            color: AppColors.textDark,
                            fontSize: 16,
                          ),
                        ),
                        if (email.isNotEmpty)
                          Text(
                            email,
                            style: const TextStyle(
                              fontFamily: FontFamily.poppinsRegular,
                              color: AppColors.textGrey,
                              fontSize: 12,
                            ),
                          ),
                        if (company.isNotEmpty)
                          Text(
                            company,
                            style: const TextStyle(
                              fontFamily: FontFamily.poppinsMedium,
                              color: AppColors.appColor,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: (){
                      context.read<SettingProvider>().getMeApi();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingView(),
                        ),
                      );
                    },
                    child: Card(
                      color: Colors.white,
                      elevation: 3,
                        child: Icon(Icons.settings,color: Colors.grey,size: 25,)),
                  )
                ],
              ),
            ),
            Divider(color: Color(0xFFD7DEDC)),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _DrawerTile(
                      icon: Icons.fact_check_outlined,
                      title: 'Approvals',
                      subtitle: 'Review requests waiting on you',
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
                      subtitle: 'Manage your availability status',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WhoIsAwayScreen(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.account_tree_outlined,
                      title: 'Org Chart',
                      subtitle:
                          'View organization structure and reporting hierarchy',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OrgChartScreen(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    if (userRole != 'USER')
                      _DrawerTile(
                        icon: Icons.exit_to_app_rounded,
                        title: 'Exits',
                        subtitle:
                            'Manage resignations and full & final settlement',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ExitsScreen(),
                            ),
                          ).then((_) {
                            onChildScreenClosed?.call();
                          });
                        },
                      ),
                    _DrawerTile(
                      icon: Icons.groups_outlined,
                      title: 'My Team',
                      subtitle: 'View your team members and their details',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MyTeamScreen(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.folder_outlined,
                      title: 'My Documents',
                      subtitle: 'Upload your documents and files',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DocumentsScreen(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.format_quote_rounded,
                      title: 'Daily Thoughts',
                      subtitle: 'Quotes to start your day',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DailyThoughtsScreen(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.calendar_month_sharp,
                      title: 'Leave',
                      subtitle: 'Apply and manage leave requests',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) {
                              return LeaveScreen(showBack: true);
                            },
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),

                    if (userRole != 'USER')
                      _DrawerTile(
                        icon: Icons.person,
                        title: 'Employee',
                        subtitle: 'Manage employees and employee details',
                        onTap: () {
                          Navigator.pop(context);
                          context.read<EmployeeProvider>().initializeEmployee();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const EmployeeView(),
                            ),
                          ).then((_) {
                            onChildScreenClosed?.call();
                          });
                        },
                      ),
                    _DrawerTile(
                      icon: Icons.receipt_long_rounded,
                      title: 'Expenses',
                      subtitle: 'Submit and track expense claims',
                      onTap: () {
                        Navigator.pop(context);

                        Navigator.pushNamed(context, AppRoutes.expenses).then((
                          _,
                        ) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.payments_outlined,
                      title: 'Salary',
                      subtitle: 'Bank, salary, slips and tax details',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SalaryScreen(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    if (userRole == 'ADMIN' || userRole == 'HR')
                      _DrawerTile(
                        icon: Icons.account_balance_wallet_rounded,
                        title: 'Earnings',
                        subtitle: 'Manage employee earnings and overtime',
                        onTap: () {
                          Navigator.pop(context);

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EarningsScreen(),
                            ),
                          ).then((_) {
                            onChildScreenClosed?.call();
                          });
                        },
                      ),

                    if (userRole != 'USER')
                      _DrawerTile(
                        icon: Icons.business_rounded,
                        title: 'Department',
                        subtitle: 'Organize teams and departments',
                        onTap: () {
                          Navigator.pop(context);
                          context
                              .read<DepartmentProvider>()
                              .initializeDepartment();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const DepartmentView(),
                            ),
                          ).then((_) {
                            onChildScreenClosed?.call();
                          });
                        },
                      ),
                    _DrawerTile(
                      icon: Icons.handshake_outlined,
                      title: 'CRM',
                      subtitle: userRole == 'USER'
                          ? 'Leads, tasks and contacts'
                          : 'Leads, tasks, deals and contacts',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CrmScreen(
                              onChildScreenClosed: onChildScreenClosed,
                            ),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.forum_rounded,
                      title: 'Wall',
                      subtitle: 'Company posts and announcements',
                      onTap: () {
                        Navigator.pop(context);

                        Navigator.pushNamed(context, AppRoutes.wall).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),

                    _DrawerTile(
                      icon: Icons.support_agent_rounded,
                      title: 'Helpdesk',
                      subtitle: 'HR, payroll and IT support tickets',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpdeskScreen(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                    if (userRole != 'USER')
                      _DrawerTile(
                        icon: Icons.inventory_2_outlined,
                        title: 'Assets',
                        subtitle:
                            'Laptops, phones, ID cards: who has what. Return them before the final settlement.',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, AppRoutes.assets).then((
                            _,
                          ) {
                            onChildScreenClosed?.call();
                          });
                        },
                      ),
                    // if (userRole != 'USER' && userRole != 'HR')
                    //   _DrawerTile(
                    //     icon: Icons.settings,
                    //     title: 'Setting',
                    //     subtitle: 'Account and tenant settings',
                    //     onTap: () {
                    //       Navigator.pop(context);
                    //       context.read<SettingProvider>().getMeApi();
                    //       Navigator.push(
                    //         context,
                    //         MaterialPageRoute(
                    //           builder: (context) => const SettingView(),
                    //         ),
                    //       ).then((_) {
                    //         onChildScreenClosed?.call();
                    //       });
                    //     },
                    //   ),
                    _DrawerTile(
                      icon: Icons.business_outlined,
                      title: 'Company Setting',
                      subtitle: 'Manage company profile and preferences',
                      onTap: () {
                        Navigator.pop(context);

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CompanySettingView(),
                          ),
                        ).then((_) {
                          onChildScreenClosed?.call();
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _logout(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD32F2F),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: const Text(
                    'Log out',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.appColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.appColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          color: AppColors.textDark,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsRegular,
          color: AppColors.textGrey,
          fontSize: 12,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeCount > 0)
            Container(
              constraints: const BoxConstraints(minWidth: 22),
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE53935),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  color: Colors.white,
                  fontSize: 11,
                ),
              ),
            ),
          const Icon(Icons.chevron_right, color: AppColors.textGrey),
        ],
      ),
    );
  }
}

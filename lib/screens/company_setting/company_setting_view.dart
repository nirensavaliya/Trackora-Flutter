import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/routes.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../Setting/SettingView.dart';
import 'package:trackora/core/constants/App_Font.dart';

class CompanySettingView extends StatelessWidget {
  const CompanySettingView({super.key, this.clientCode});

  final String? clientCode;

  static final List<_SettingSection> _sections = [
    _SettingSection('Organisation', [
      _SettingItem(
        icon: Icons.business_outlined,
        title: 'Company',
        subtitle: 'View and manage company profile',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.companyProfile);
        },
      ),
      _SettingItem(
        icon: Icons.account_tree_outlined,
        title: 'Branches',
        subtitle: 'Add and manage company branches',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.branches);
        },
      ),
      _SettingItem(
        icon: Icons.badge_outlined,
        title: 'Designations',
        subtitle: 'Add and manage job designations',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.designation);
        },
      ),
      _SettingItem(
        icon: Icons.stairs_outlined,
        title: 'Grades',
        subtitle: 'Add and manage employee grades',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.grades);
        },
      ),
    ]),
    _SettingSection('Attendance & Leave', [
      _SettingItem(
        icon: Icons.weekend_outlined,
        title: 'Weekly Offs',
        subtitle: 'Set weekly off days',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.weeklyOff);
        },
      ),
      _SettingItem(
        icon: Icons.fact_check_outlined,
        title: 'Attendance Policy',
        subtitle: 'Manage attendance rules',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.attendancePolicy);
        },
      ),
      _SettingItem(
        icon: Icons.celebration_outlined,
        title: 'Holidays',
        subtitle: 'Add and manage the holiday list',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.companyHolidays);
        },
      ),
      _SettingItem(
        icon: Icons.event_available_outlined,
        title: 'Leave Policies',
        subtitle: 'Manage leave types and rules',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.leavePolicy);
        },
      ),
    ]),
    _SettingSection('Payroll & Employee Setup', [
      _SettingItem(
        icon: Icons.payments_outlined,
        title: 'Payroll',
        subtitle: 'Manage payroll settings',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.payRollSetting);
        },
      ),
      _SettingItem(
        icon: Icons.mail_outline_rounded,
        title: 'Letter Templates',
        subtitle: 'Create and manage letter formats',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.letterTemplate);
        },
      ),
      _SettingItem(
        icon: Icons.list_alt_rounded,
        title: 'Employee Fields',
        subtitle: 'Manage employee form fields',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.employeeField);
        },
      ),
    ]),
    _SettingSection('Access & Approvals', [
      _SettingItem(
        icon: Icons.admin_panel_settings_outlined,
        title: 'Roles & Permissions',
        subtitle: 'Define roles and their access',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.rolePermission);
        },
      ),
      _SettingItem(
        icon: Icons.manage_accounts_outlined,
        title: 'Users & Roles',
        subtitle: 'Assign roles to users',
        onTap: (context) {},
      ),
      _SettingItem(
        icon: Icons.approval_outlined,
        title: 'Approval Flows',
        subtitle: 'Set up approval levels',
        onTap: (context) {},
      ),
      _SettingItem(
        icon: Icons.lock_reset_rounded,
        title: 'Change Password',
        subtitle: 'Update your account password',
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.changePassword);
        },
      ),
      _SettingItem(
        icon: Icons.password_rounded,
        title: 'Reset Password',
        subtitle: 'Set a new password for your account',
        onTap: (context) {
          final token = GetStorageData.readString(GetStorageData.token);

          if (token == null || token.toString().isEmpty) {
            Fluttertoast.showToast(msg: 'Please log in again');
            return;
          }

          Navigator.pushNamed(
            context,
            AppRoutes.resetPassword,
            arguments: token.toString(),
          );
        },
      ),
      _SettingItem(
        icon: Icons.privacy_tip_outlined,
        title: 'Privacy Policy',
        subtitle: 'Read how we collect and use your data',
        onTap: (context) {
          _openLink('https://trackora.gelaiinfotech.com/privacy-policy');
        },
      ),
      _SettingItem(
        icon: Icons.description_outlined,
        title: 'Terms & Conditions',
        subtitle: 'Read the terms for using Trackora',
        onTap: (context) {
          _openLink('https://trackora.gelaiinfotech.com/terms');
        },
      ),
    ]),
  ];
  static Future<void> _openLink(String url) async {
    try {
      final uri = Uri.parse(url);

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        Fluttertoast.showToast(
          msg: 'Unable to open link',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: AppColors.danger,
          textColor: Colors.white,
        );
      }
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Something went wrong while opening the link',
        toastLength: Toast.LENGTH_SHORT,
        backgroundColor: AppColors.danger,
        textColor: Colors.white,
      );
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Company Settings',
        showAction: false,
        onTap: () {},
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(15, 20, 15, 30),
        children: [
          if (clientCode != null && clientCode!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: Text(
                'Client code $clientCode',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.appColor,
                ),
              ),
            ),
          for (final section in _sections) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 6, bottom: 10),
              child: Text(
                section.title,
                style: TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textGrey,
                ),
              ),
            ),
            for (final item in section.items)
              CommonSettingTile(
                icon: item.icon,
                title: item.title,
                subtitle: item.subtitle,
                onTap: () => item.onTap(context),
              ),
          ],
        ],
      ),
    );
  }
}

class _SettingSection {
  final String title;
  final List<_SettingItem> items;

  const _SettingSection(this.title, this.items);
}

class _SettingItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final void Function(BuildContext context) onTap;

  const _SettingItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

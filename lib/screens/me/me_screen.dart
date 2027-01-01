import 'package:flutter/material.dart';
import 'package:trackora/app/routes.dart';
import 'package:trackora/core/constants/app_colors.dart';

class MeScreen extends StatefulWidget {
  const MeScreen({super.key});

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  bool appLockEnabled = false;

  late final List<_MeSection> sections = [
    _MeSection('Payslips', [
      _MeFeature(
        title: 'Payslips',
        subtitle: 'View payslips and salary details',
        icon: Icons.receipt_long_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.salary);
        },
      ),
    ]),

    _MeSection('Tax & Declaration', [
      _MeFeature(
        title: 'Tax & Declaration',
        subtitle: 'Manage Form 16 and tax declarations',
        icon: Icons.request_quote_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.taxDeclaration);
        },
      ),
    ]),

    _MeSection('Expenses', [
      _MeFeature(
        title: 'Expenses & Claims',
        subtitle: 'Manage expenses and advances',
        icon: Icons.receipt_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.expenses);
        },
      ),
    ]),

    _MeSection('Loans', [
      _MeFeature(
        title: 'Loans',
        subtitle: 'Manage loans and advance requests',
        icon: Icons.account_balance_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.loans);
        },
      ),
    ]),

    _MeSection('Profile', [
      _MeFeature(
        title: 'Profile',
        subtitle: 'Manage personal details and documents',
        icon: Icons.person_outline,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.setting);
        },
      ),
    ]),

    _MeSection('Assets', [
      _MeFeature(
        title: 'Assets',
        subtitle: 'View assets and report incidents',
        icon: Icons.devices_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.assets);
        },
      ),
    ]),

    _MeSection('Help Desk', [
      _MeFeature(
        title: 'Help Desk',
        subtitle: 'Create and track support tickets',
        icon: Icons.support_agent_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.helpdesk);
        },
      ),
    ]),

    _MeSection('Tasks', [
      _MeFeature(
        title: 'Tasks',
        subtitle: 'View and track assigned tasks',
        icon: Icons.task_alt_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.task);
        },
      ),
    ]),

    _MeSection('Resignation & Exit', [
      _MeFeature(
        title: 'Resignation & Exit',
        subtitle: 'Manage resignation and exit process',
        icon: Icons.exit_to_app_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.exits);
        },
      ),
    ]),

    _MeSection('Settings', [
      _MeFeature(
        title: 'Settings',
        subtitle: 'Manage app preferences and security',
        icon: Icons.settings_outlined,
        onTap: (context) => _showMessage(context, 'Settings'),
      ),
    ]),

    _MeSection('Teams', [
      _MeFeature(
        title: 'Team',
        subtitle: 'View team and employee directory',
        icon: Icons.groups_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.myTeam);
        },
      ),
      _MeFeature(
        title: 'Org Chart',
        subtitle: 'View company hierarchy and reporting structure',
        icon: Icons.account_tree_outlined,
        onTap: (context) {
          Navigator.pushNamed(context, AppRoutes.orgChart);
        },
      ),
    ]),
  ];

  void _showMessage(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _featureTile(_MeFeature feature) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => feature.onTap(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            child: Row(
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: AppColors.appColor.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    feature.icon,
                    color: AppColors.appColor,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feature.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF263B39),
                        ),
                      ),
                      Text(
                        feature.subtitle,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.textGrey.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
        children: [
          for (final section in sections) ...[
            Padding(
              padding: const EdgeInsets.only(
                left: 3,
                top: 12,
                bottom: 11,
              ),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 15,
                    decoration: BoxDecoration(
                      color: AppColors.appColor,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    section.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                      color: AppColors.textGrey,
                    ),
                  ),
                ],
              ),
            ),
            for (final feature in section.features)
              _featureTile(feature),
            const SizedBox(height: 5),
          ],
        ],
      ),
    );
  }
}

class _MeSection {
  final String title;
  final List<_MeFeature> features;

  const _MeSection(this.title, this.features);
}

class _MeFeature {
  final String title;
  final String subtitle;
  final IconData icon;
  final Function(BuildContext) onTap;

  const _MeFeature({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}

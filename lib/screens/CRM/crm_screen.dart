import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/screens/CRM/Contact/Provider/contact_provider.dart';
import 'package:trackora/screens/CRM/Contact/contact_view.dart';
import 'package:trackora/screens/CRM/Leads/Leades_View.dart';
import 'package:trackora/screens/CRM/Task/Provider/TaskProvider.dart';
import 'package:trackora/screens/CRM/Task/Task_View.dart';
import 'package:trackora/screens/deals/deals_screen.dart';

import 'Report/crm_report_view.dart';
import 'package:trackora/core/constants/App_Font.dart';

class CrmScreen extends StatelessWidget {
  const CrmScreen({super.key, this.onChildScreenClosed});

  final VoidCallback? onChildScreenClosed;

  String get _role => (GetStorageData.readString(GetStorageData.userType) ?? '')
      .toString()
      .trim()
      .toUpperCase();

  Future<void> _open(BuildContext context, Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    onChildScreenClosed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final showDeals = _role != 'USER';
    final items = <_CrmItem>[
      _CrmItem(
        icon: Icons.person_search_rounded,
        title: 'Leads',
        subtitle: 'Track leads and follow-ups',
        onTap: () => _open(context, const LeadView()),
      ),
      _CrmItem(
        icon: Icons.task_alt_rounded,
        title: 'Task',
        subtitle: 'Manage tasks and follow-ups',
        onTap: () {
          final tasks = context.read<TaskProvider>();
          tasks.getTaskSummary();
          tasks.getPeople();
          tasks.getLeads();
          _open(context, const TaskView());
        },
      ),
      if (showDeals)
        _CrmItem(
          icon: Icons.local_offer_rounded,
          title: 'Deals',
          subtitle: 'Manage deals and opportunities',
          onTap: () => _open(context, const DealsScreen()),
        ),
      _CrmItem(
        icon: Icons.contacts_rounded,
        title: 'Contact',
        subtitle: 'Manage contacts and customers',
        onTap: () {
          context.read<ContactProvider>().getContact();
          _open(context, const ContactView());
        },
      ),
      _CrmItem(
        icon: Icons.bar_chart_rounded,
        title: 'Reports',
        subtitle: 'Pipeline, funnel and more',
        onTap: () => _open(context, const ReportsView()),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: WorkforceAppBar(title: 'CRM', showAction: false, onTap: () {}),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text(
              showDeals
                  ? 'Leads, tasks, deals and contacts'
                  : 'Leads, tasks and contacts',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 14),
            for (final item in items) ...[
              _CrmTile(item: item),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _CrmItem {
  const _CrmItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _CrmTile extends StatelessWidget {
  const _CrmTile({required this.item});

  final _CrmItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EEED)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.appColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: AppColors.appColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1F2A30),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF)),
            ],
          ),
        ),
      ),
    );
  }
}

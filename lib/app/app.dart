import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:trackora/app/routes.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/CRM/Contact/Provider/contact_provider.dart';
import 'package:trackora/screens/CRM/Leads/Provider/LeadesProvider.dart';
import 'package:trackora/screens/CRM/Task/Provider/TaskProvider.dart';
import 'package:trackora/screens/Department/Provider/Department_provider.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';
import 'package:trackora/screens/Report/Provider/Report_Provider.dart';
import 'package:trackora/screens/Setting/Provider/Setting_Provider.dart';
import 'package:trackora/screens/attendance/Provider/attendance_provider.dart';
import 'package:trackora/screens/splash/providers/splash_provider.dart';
import 'package:trackora/screens/splash/splash_screen.dart';
import 'package:trackora/screens/wall/provider/wall_provider.dart';
import 'package:trackora/screens/who_is_away/providers/who_is_away_provider.dart';

import '../screens/Earnings/Provider/earnings_provider.dart';
import '../screens/Setting/Provider/address_provider.dart';
import '../screens/Setting/Provider/education_provider.dart';
import '../screens/Setting/Provider/experience_provider.dart';
import '../screens/Setting/Provider/emergency_contact_provider.dart';
import '../screens/Setting/Provider/family_provider.dart';
import '../screens/Setting/Provider/personal_profile_provider.dart';
import '../screens/Setting/Provider/reference_provider.dart';
import '../screens/Setting/Provider/relatives_provider.dart';
import '../screens/attendance/Provider/attendace_request_provider.dart';
import '../screens/attendance/Provider/muster_provider.dart';
import '../screens/attendance/Provider/roster_provider.dart';
import '../screens/deals/Provider/DealsProvider.dart';
import '../screens/documents/providers/documents_providers.dart';
import '../screens/exits/provider/exit_provider.dart';
import '../screens/expenses/provider/expense_provider.dart';
import '../screens/helpdesk/providers/helpdesk_provider.dart';
import '../screens/home/providers/home_provider.dart';
import '../screens/approvals/providers/approval_provider.dart';
import '../screens/my_team/providers/my_team_provider.dart';
import '../screens/notifications/providers/notification_provider.dart';
import '../screens/org_chart/providers/org_chart_provider.dart';
import '../screens/salary/providers/salary_provider.dart';
import '../screens/leave/providers/leave_provider.dart';
import '../screens/leave/providers/leave_types_provider.dart';

class TrackoraApp extends StatelessWidget {
  const TrackoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // App / session
        ChangeNotifierProvider(create: (_) => SplashProvider()..init()),

        ChangeNotifierProvider(create: (_) => HomeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => ApprovalProvider()),
        ChangeNotifierProvider(create: (_) => MusterProvider()),
        ChangeNotifierProvider(create: (_) => RosterProvider()),
        ChangeNotifierProvider(create: (_) => AttendanceRequestProvider()),
        // Core modules — create only; load data in screen/drawer (after login)
        ChangeNotifierProvider(create: (_) => LeaveProvider()),
        ChangeNotifierProvider(create: (_) => LeaveTypesProvider()),
        ChangeNotifierProvider(create: (_) => AttendanceProvider()),
        ChangeNotifierProvider(create: (_) => ReportProvider()),

        // HR / CRM modules
        ChangeNotifierProvider(create: (_) => EmployeeProvider()),
        ChangeNotifierProvider(create: (_) => DepartmentProvider()),
        ChangeNotifierProvider(create: (_) => LeadProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => ContactProvider()),
        ChangeNotifierProvider(create: (_) => SettingProvider()),
        ChangeNotifierProvider(create: (_) => HelpdeskProvider()),
        ChangeNotifierProvider(create: (_) => WallProvider()),

        ChangeNotifierProvider(create: (_) => DealsProvider()),
        ChangeNotifierProvider(create: (_) => EarningsProvider()),
        ChangeNotifierProvider(create: (_) => SalaryProvider()),
        ChangeNotifierProvider(create: (_) => WhoIsAwayProvider()),
        ChangeNotifierProvider(create: (_) => OrgChartProvider()),
        ChangeNotifierProvider(create: (_) => MyTeamProvider()),
        ChangeNotifierProvider(create: (_) => DocumentsProvider()),
        ChangeNotifierProvider(create: (_) => PersonalInfoProvider()),
        ChangeNotifierProvider(create: (_) => AddressProvider()),
        ChangeNotifierProvider(create: (_) => EmergencyContactProvider()),
        ChangeNotifierProvider(create: (_) => EducationProvider()),
        ChangeNotifierProvider(create: (_) => ExperienceProvider()),
        ChangeNotifierProvider(create: (_) => FamilyProvider()),
        ChangeNotifierProvider(create: (_) => RelativeProvider()),
        ChangeNotifierProvider(create: (_) => ReferenceProvider()),
        ChangeNotifierProvider(create: (_) => MyTeamProvider()),
        ChangeNotifierProvider(create: (_) => ExitProvider()),
        ChangeNotifierProvider(create: (_) => ExpenseProvider()),
      ],
      child: AnnotatedRegion(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.dark,
        ),
        child: MaterialApp(
          navigatorKey: navigatorKey,
          title: 'Trackora',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: AppColors.appColor),
            scaffoldBackgroundColor: AppColors.scaffoldBg,
            fontFamily: 'Inter_Regular',
            useMaterial3: true,
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
                TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
              },
            ),
          ),
          home: const SplashScreen(),
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      ),
    );
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

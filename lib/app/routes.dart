import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/screens/CRM/Contact/Provider/contact_provider.dart';
import 'package:trackora/screens/CRM/Contact/contact_view.dart';
import 'package:trackora/screens/CRM/Leads/Leades_View.dart';
import 'package:trackora/screens/CRM/Task/Provider/TaskProvider.dart';
import 'package:trackora/screens/CRM/Task/Task_View.dart';
import 'package:trackora/screens/Department/Department_view.dart';
import 'package:trackora/screens/Department/Provider/Department_provider.dart';

import 'package:trackora/screens/OnBoarding/OnBoardingView.dart';
import 'package:trackora/screens/Setting/Provider/Setting_Provider.dart';
import 'package:trackora/screens/Setting/SettingView.dart';
import 'package:trackora/screens/Setting/address/address_view.dart';
import 'package:trackora/screens/Setting/education/education_view.dart';
import 'package:trackora/screens/Setting/experience/experience_view.dart';
import 'package:trackora/screens/Setting/emergency/emergency_contact_view.dart';
import 'package:trackora/screens/Setting/family/family_view.dart';
import 'package:trackora/screens/Setting/insurance/insurance_screen.dart';
import 'package:trackora/screens/Setting/organization_policy/organization_policy_screen.dart';
import 'package:trackora/screens/Setting/personal_profile/personal_profile_view.dart';
import 'package:trackora/screens/Setting/references/references_view.dart';
import 'package:trackora/screens/Setting/relatives/relatives_view.dart';
import 'package:trackora/screens/attendance/attendance_screen.dart';
import 'package:trackora/screens/bottom-bar/bottm_bar_screen.dart';
import 'package:trackora/screens/company_setting/attendance-policy/attendance_policy_view.dart';
import 'package:trackora/screens/company_setting/designations/designation_view.dart';
import 'package:trackora/screens/company_setting/grade/grade_view.dart';
import 'package:trackora/screens/company_setting/leave-policy/leave_policy_view.dart';
import 'package:trackora/screens/company_setting/branches/branch_view.dart';
import 'package:trackora/screens/company_setting/company/company_profile_view.dart';
import 'package:trackora/screens/company_setting/letter-template/letter_template_view.dart';
import 'package:trackora/screens/company_setting/payroll-setting/payroll_setting_view.dart';
import 'package:trackora/screens/company_setting/role-permission/role_permission_view.dart';
import 'package:trackora/screens/company_setting/weekly-off/weekly_off_view.dart';
import 'package:trackora/screens/deals/deals_screen.dart';
import 'package:trackora/screens/face-verify/providers/face_verify_provider.dart';
import 'package:trackora/screens/leave/leave_screen.dart';
import 'package:trackora/screens/Report/Report_View.dart';
import 'package:trackora/screens/my_team/my_team_screen.dart';

import '../screens/Earnings/earnings_screen.dart';
import '../screens/Employee/Employee_view.dart';
import '../screens/Employee/Provider/employee_provider.dart';
import '../screens/Setting/past_work/past_work_screen.dart';
import '../screens/Setting/profile/my_profile_view.dart';
import '../screens/Setting/reset_password_view.dart';
import '../screens/assets/assets_screen.dart';
import '../screens/assets/provider/asset_provider.dart';
import '../screens/auth/change_password/change_password_screen.dart';
import '../screens/auth/change_password/providers/change_password_provider.dart';
import '../screens/auth/forgot_password/forgot_password_screen.dart';
import '../screens/bulk_operations/bulk_operations_screen.dart';
import '../screens/bulk_operations/provider/bulk_operations_provider.dart';
import '../screens/company_setting/employee-field/employee_field_view.dart';
import '../screens/company_setting/holidays/company_holiday_view.dart';
import '../screens/documents/documents_Screen.dart';
import '../screens/documents/providers/documents_providers.dart';
import '../screens/exits/exits_screen.dart';
import '../screens/exits/provider/exit_provider.dart';
import '../screens/expenses/expenses_screen.dart';
import '../screens/expenses/provider/expense_provider.dart';
import '../screens/loans/loans_screens.dart';
import '../screens/loans/provider/loan_provider.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/auth/login/login_screen.dart';
import '../screens/auth/providers/login_provider.dart';
import '../screens/auth/providers/sign_up_provider.dart';
import '../screens/auth/signup/sign_up_screen.dart';
import '../screens/face-verify/face_verify_screen.dart';
import '../screens/helpdesk/helpdesk_screen.dart';
import '../screens/org_chart/org_chart_screen.dart';
import '../screens/salary/providers/salary_provider.dart';
import '../screens/salary/salary_screen.dart';
import '../screens/shift/shift_view.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/wall/provider/wall_provider.dart';
import '../screens/wall/wall_screen.dart';

class AppRoutes {
  static const String splashScreen = "/";
  static const String homeScreen = "/HomeScreen";
  static const String loginScreen = "/LoginScreen";
  static const String forgotPassword = "/ForgotPassword";
  static const String resetPassword = '/reset-password';
  static const String signUpScreen = "/SignUpScreen";
  static const String faceVerify = '/faceVerify';
  static const String onboarding = "/OnBoardingView";
  static const String attendance = "/AttendanceScreen";
  static const String leave = '/LeaveScreen';
  static const String report = '/ReportView';
  static const String employee = '/EmployeeView';
  static const String departmentView = '/DepartmentView';
  static const String leads = '/LeadView';
  static const String expenses = '/Expenses';
  static const String earning = '/Earning';
  static const String task = '/TaskView';
  static const String contact = '/Contact';
  static const String deals = '/Deals';
  static const String setting = '/SettingView';
  static const String changePassword = '/ChangePassword';
  static const String myProfile = '/my-profile';
  static const String wall = '/WallScreen';
  static const String helpdesk = '/Helpdesk';
  static const String assets = '/Assets';
  static const String notifications = '/NotificationsScreen';
  static const String personalProfile = '/PersonalInfoScreen';
  static const String address = '/address';
  static const String emergencyContact = '/emergencyContact';
  static const String education = '/education';
  static const String experience = '/experience';
  static const String family = '/family';
  static const String relatives = '/relatives';
  static const String references = '/references';
  static const String exits = '/Exits';
  static const String companySetting = '/companySetting';
  static const String designation = '/designation';
  static const String grades = '/grades';
  static const String shift = '/shift';
  static const String weeklyOff = '/weeklyOff';
  static const String attendancePolicy = '/attendancePolicy';
  static const String companyHolidays = '/companyHolidays';
  static const String leavePolicy = '/leavePolicy';
  static const String payRollSetting = '/payRollSetting';
  static const String companyProfile = '/companyProfile';
  static const String branches = '/branches';
  static const String letterTemplate = '/letterTemplate';
  static const String employeeField = '/employeeField';
  static const String rolePermission = '/rolePermission';
  static const String bulkOperations = '/BulkOperations';
  static const String taxDeclaration = '/TaxDeclaration';
  static const String salary = '/SalaryScreen';
  static const String loans = '/LoansScreens';
  static const String myTeam = '/MyTeamScreen';
  static const String orgChart = '/OrgChartScreen';
  static const String pastEmployment = '/PastWorkScreen';
  static const String insurance = '/InsuranceScreen';
  static const String organizationPolicy = '/OrganizationPolicyScreen';
  static const String documents = '/Documents';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splashScreen:
        return MaterialPageRoute(builder: (_) => const SplashScreen());

      case homeScreen:
        // HomeProvider already in MultiProvider (app.dart)
        return MaterialPageRoute(builder: (_) => const BottomBarScreen());

      case onboarding:
        return MaterialPageRoute(builder: (_) => const OnBoardingView());

      case myTeam:
        return MaterialPageRoute(builder: (_) => const MyTeamScreen());

      case orgChart:
        return MaterialPageRoute(builder: (_) => const OrgChartScreen());

      case loginScreen:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => LoginProvider(),
            child: const LoginScreen(),
          ),
        );

      case AppRoutes.forgotPassword:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => LoginProvider(),
            child: const ForgotPasswordScreen(),
          ),
        );
      case AppRoutes.resetPassword:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) =>
              ResetPasswordView(token: settings.arguments as String?),
        );

      case signUpScreen:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => SignUpProvider(),
            child: const SignUpScreen(),
          ),
        );

      case wall:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => WallProvider()..getHolidays(),
            child: const WallScreen(),
          ),
        );
      case exits:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => ExitProvider(),
            child: const ExitsScreen(),
          ),
        );
      case helpdesk:
        return MaterialPageRoute(builder: (_) => const HelpdeskScreen());

      case taxDeclaration:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => SalaryProvider(),
            child: const SalaryScreen(mode: SalaryMode.manageTax),
          ),
        );

      case salary:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => SalaryProvider(),
            child: const SalaryScreen(mode: SalaryMode.payDetails),
          ),
        );
      case loans:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => LoanProvider(),
            child: const LoansScreen(),
          ),
        );
      case assets:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => AssetProvider()..fetchAssets(),
            child: const AssetsScreen(),
          ),
        );
      case attendance:
        // AttendanceProvider already global; screen loads in initState
        return MaterialPageRoute(builder: (_) => const AttendanceScreen());

      case faceVerify:
        // Screen-scoped provider (not in app MultiProvider)
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => FaceVerifyProvider(),
            child: const FaceVerifyScreen(),
          ),
        );

      case leave:
        return MaterialPageRoute(builder: (_) => const LeaveScreen());

      case report:
        return MaterialPageRoute(builder: (_) => const ReportView());

      case employee:
        return MaterialPageRoute(
          builder: (context) {
            context.read<EmployeeProvider>().initializeEmployee();
            return const EmployeeView();
          },
        );

      case AppRoutes.bulkOperations:
        return MaterialPageRoute(
          builder: (context) => ChangeNotifierProvider(
            create: (_) => BulkOperationsProvider(
              employeeProvider: context.read<EmployeeProvider>(),
            )..loadEmployees(),
            child: const BulkOperationsScreen(),
          ),
        );

      case departmentView:
        return MaterialPageRoute(
          builder: (context) {
            context.read<DepartmentProvider>().initializeDepartment();
            return const DepartmentView();
          },
        );
      case expenses:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => ExpenseProvider(),
            child: const ExpensesScreen(),
          ),
        );
      case earning:
        return MaterialPageRoute(builder: (_) => const EarningsScreen());

      case leads:
        return MaterialPageRoute(builder: (_) => const LeadView());

      case task:
        return MaterialPageRoute(
          builder: (context) {
            final tasks = context.read<TaskProvider>();
            tasks.getTaskSummary();
            tasks.getPeople();
            tasks.getLeads();
            return const TaskView();
          },
        );

      case contact:
        return MaterialPageRoute(
          builder: (context) {
            context.read<ContactProvider>().getContact();
            return const ContactView();
          },
        );
      case AppRoutes.documents:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => DocumentsProvider(),
            child: const DocumentsScreen(),
          ),
        );
      case deals:
        // ReportProvider already global; ReportView.initState → initialize
        return MaterialPageRoute(builder: (_) => const DealsScreen());

      case notifications:
        return MaterialPageRoute(builder: (_) => const NotificationsScreen());

      case setting:
        return MaterialPageRoute(
          builder: (context) {
            context.read<SettingProvider>().getMeApi();
            return const SettingView();
          },
        );

      case AppRoutes.myProfile:
        return MaterialPageRoute(builder: (_) => const MyProfileView());

      case AppRoutes.personalProfile:
        return MaterialPageRoute(builder: (_) => const PersonalInfoScreen());

      case AppRoutes.address:
        return MaterialPageRoute(builder: (_) => const AddressView());

      case AppRoutes.emergencyContact:
        return MaterialPageRoute(builder: (_) => const EmergencyContactView());

      case AppRoutes.education:
        return MaterialPageRoute(builder: (_) => const EducationView());

      case AppRoutes.experience:
        return MaterialPageRoute(builder: (_) => const ExperienceView());

      case AppRoutes.family:
        return MaterialPageRoute(builder: (_) => const FamilyView());

      case AppRoutes.relatives:
        return MaterialPageRoute(builder: (_) => const RelativeView());

      case AppRoutes.pastEmployment:
        return MaterialPageRoute(builder: (_) => const PastWorkScreen());

      case AppRoutes.insurance:
        return MaterialPageRoute(builder: (_) => const InsuranceScreen());

      case AppRoutes.organizationPolicy:
        return MaterialPageRoute(builder: (_) => const OrganizationPolicyScreen());

      case AppRoutes.references:
        return MaterialPageRoute(builder: (_) => const ReferencesView());

      case AppRoutes.designation:
        return MaterialPageRoute(builder: (_) => const DesignationView());

      case AppRoutes.grades:
        return MaterialPageRoute(builder: (_) => const GradeView());

      case AppRoutes.shift:
        return MaterialPageRoute(builder: (_) => const ShiftView());

      case AppRoutes.weeklyOff:
        return MaterialPageRoute(builder: (_) => const WeeklyOffView());

      case AppRoutes.attendancePolicy:
        return MaterialPageRoute(builder: (_) => const AttendancePolicyView());

      case AppRoutes.companyHolidays:
        return MaterialPageRoute(builder: (_) => const CompanyHolidayView());

      case AppRoutes.leavePolicy:
        return MaterialPageRoute(builder: (_) => const LeavePolicyView());

      case AppRoutes.payRollSetting:
        return MaterialPageRoute(builder: (_) => const PayrollSettingView());

      case AppRoutes.companyProfile:
        return MaterialPageRoute(builder: (_) => const CompanyProfileView());

      case AppRoutes.branches:
        return MaterialPageRoute(builder: (_) => const BranchView());

      case AppRoutes.letterTemplate:
        return MaterialPageRoute(builder: (_) => const LetterTemplateView());

      case AppRoutes.employeeField:
        return MaterialPageRoute(builder: (_) => const CustomFieldView());

      case AppRoutes.rolePermission:
        return MaterialPageRoute(builder: (_) => const RoleView());

      case AppRoutes.changePassword:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => ChangePasswordProvider(),
            child: const ChangePasswordScreen(),
          ),
        );

      default:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
    }
  }
}

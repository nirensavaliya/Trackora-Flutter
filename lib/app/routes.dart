import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/screens/CRM/Contact/Provider/contact_provider.dart';
import 'package:trackora/screens/CRM/Contact/contact_view.dart';
import 'package:trackora/screens/CRM/Leads/Leades_View.dart';
import 'package:trackora/screens/CRM/Task/Provider/TaskProvider.dart';
import 'package:trackora/screens/CRM/Task/Task_View.dart';
import 'package:trackora/screens/Department/Department_view.dart';
import 'package:trackora/screens/Department/Provider/Department_provider.dart';
import 'package:trackora/screens/Employee/Employee_view.dart';
import 'package:trackora/screens/Employee/Provider/employee_provider.dart';
import 'package:trackora/screens/OnBoarding/OnBoardingView.dart';
import 'package:trackora/screens/Setting/Provider/Setting_Provider.dart';
import 'package:trackora/screens/Setting/SettingView.dart';
import 'package:trackora/screens/Setting/address/address_view.dart';
import 'package:trackora/screens/Setting/education/education_view.dart';
import 'package:trackora/screens/Setting/experience/experience_view.dart';
import 'package:trackora/screens/Setting/emergency/emergency_contact_view.dart';
import 'package:trackora/screens/Setting/family/family_view.dart';
import 'package:trackora/screens/Setting/personal_profile/personal_profile_view.dart';
import 'package:trackora/screens/Setting/references/references_view.dart';
import 'package:trackora/screens/Setting/relatives/relatives_view.dart';
import 'package:trackora/screens/attendance/attendance_screen.dart';
import 'package:trackora/screens/bottom-bar/bottm_bar_screen.dart';
import 'package:trackora/screens/deals/deals_screen.dart';
import 'package:trackora/screens/face-verify/providers/face_verify_provider.dart';
import 'package:trackora/screens/leave/leave_screen.dart';
import 'package:trackora/screens/Report/Report_View.dart';

import '../screens/Earnings/earnings_screen.dart';
import '../screens/Setting/profile/my_profile_view.dart';
import '../screens/auth/change_password/change_password_screen.dart';
import '../screens/auth/change_password/providers/change_password_provider.dart';
import '../screens/auth/forgot_password/forgot_password_screen.dart';
import '../screens/exits/exits_screen.dart';
import '../screens/exits/provider/exit_provider.dart';
import '../screens/expenses/expenses_screen.dart';
import '../screens/expenses/provider/expense_provider.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/auth/login/login_screen.dart';
import '../screens/auth/providers/login_provider.dart';
import '../screens/auth/providers/sign_up_provider.dart';
import '../screens/auth/signup/sign_up_screen.dart';
import '../screens/face-verify/face_verify_screen.dart';
import '../screens/helpdesk/helpdesk_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/wall/provider/wall_provider.dart';
import '../screens/wall/wall_screen.dart';

class AppRoutes {
  static const String splashScreen = "/";
  static const String homeScreen = "/HomeScreen";
  static const String loginScreen = "/LoginScreen";
  static const String forgotPassword = "/ForgotPassword";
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

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splashScreen:
        return MaterialPageRoute(builder: (_) => const SplashScreen());

      case homeScreen:
        // HomeProvider already in MultiProvider (app.dart)
        return MaterialPageRoute(builder: (_) => const BottomBarScreen());

      case onboarding:
        return MaterialPageRoute(builder: (_) => const OnBoardingView());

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
        return MaterialPageRoute(
          builder: (_) => const HelpdeskScreen(),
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
        // LeaveProvider already global; LeaveScreen.initState → loadRequests
        return MaterialPageRoute(builder: (_) => const LeaveScreen());

      case report:
        // ReportProvider already global; ReportView.initState → initialize
        return MaterialPageRoute(builder: (_) => const ReportView());

      case employee:
        return MaterialPageRoute(
          builder: (context) {
            context.read<EmployeeProvider>().initializeEmployee();
            return const EmployeeView();
          },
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
        // LeadView.initState loads data (same pattern as Attendance)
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
        return MaterialPageRoute(
          builder: (_) => const MyProfileView(),
        );

      case AppRoutes.personalProfile:
        return MaterialPageRoute(
          builder: (_) => const PersonalInfoScreen(),
        );

      case AppRoutes.address:
        return MaterialPageRoute(
          builder: (_) => const AddressView(),
        );

      case AppRoutes.emergencyContact:
        return MaterialPageRoute(
          builder: (_) => const EmergencyContactView(),
        );

      case AppRoutes.education:
        return MaterialPageRoute(
          builder: (_) => const EducationView(),
        );

      case AppRoutes.experience:
        return MaterialPageRoute(
          builder: (_) => const ExperienceView(),
        );

      case AppRoutes.family:
        return MaterialPageRoute(
          builder: (_) => const FamilyView(),
        );

      case AppRoutes.relatives:
        return MaterialPageRoute(
          builder: (_) => const RelativeView(),
        );

      case AppRoutes.references:
        return MaterialPageRoute(
          builder: (_) => const ReferencesView(),
        );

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

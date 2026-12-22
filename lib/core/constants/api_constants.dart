class ApiConstants {
  static const String baseurl = "https://crm.200.97.163.242.sslip.io/api";

  static const String login = "/auth/login";
  static const String generateAccessToken = "/auth/generate-access-token";
  static const String dashboard = "/reports/dashboard";
  static const String homeDashboard = "/dashboard";
  static const String registerTenant = "/auth/register-tenant";
  static const String forgetPassword = "/auth/forget-password";
  static const String changePassword = '/auth/change-password';
  static const String tasks = "/tasks";
  static const String earnings = "/earnings";
  static const String overtime = "/earnings/overtime";
  static const String faceRegister = "/face/register";
  static const String punchIn = "/attendance/punch-in";
  static const String punchOut = "/attendance/punch-out";
  static const String attendanceToday = "/attendance/today";
  static const String leaveTypes = "/leave/types";
  static const String leaveRequests = "/leave/requests";
  static const String getEmployees = "/employees";
  static const String assignLeave = "/leave/assign";
  static const String earning = "/earnings";
  static const String leaveBalance = "/leave/balances";
  static const String department = "/departments";
  static const String leads = "/leads";
  static const String people = "/tasks/people";
  static const String taskSummary = "/tasks/summary";
  static const String contact = "/contacts";
  static const String task = "/tasks";
  static const String tenants = "/tenants/me";
  static const String attendance = "/attendance";
  static const String employees = "/employees";
  static const String deals = "/deals";
  static const String myProfile = "/me/basic-details";
  static const String financePaymentDetails = "/me/finance/payment-details";
  static const String financeStatutoryDetails = "/me/finance/statutory-details";
  static const String financeSalarySetupTimeline =
      "/me/finance/salary-setup/timeline";
  static const String financeSalarySlipList = "/me/finance/salary-slip/list";
  static const String financeOfficialSalarySlip =
      "/me/finance/salary-slip/official_salary_slip";
  static const String taxDeclarations = "/me/tax-declarations";
  static const String taxDeclarationProof = "/me/tax-declarations/proof";
  static const String upload = "/aws/upload";
  static const String helpdeskTickets = "/helpdesk/tickets";
  static const String helpdeskAgents = "/helpdesk/agents";
  static const String helpdeskCategories = "/helpdesk/categories";
  static const String helpdeskAttachments = "/helpdesk/attachments";

  static const String posts = '/engage/posts';
  static const String postsList = '/engage/posts/list';
  static const commentsList = '/engage/comments/list';
  static const comments = '/engage/comments';
  static const reactions = '/engage/reactions';
  static const reactionsList = '/engage/reactions/list';
  static const String holidays = "/holidays";
  static const String announcements = '/dashboard/announcement';
  static const String announcementsList = '/dashboard/announcement/list';
  static const String expenses = "/expenses";
  static const String expenseCategories = "/expenses/categories";


  static const String attendanceMuster = '/attendance/muster';
  static const String roster = '/roster';
  static const String shifts = '/shifts';
  static const String attendanceRequests = '/attendance-requests';
  static const String approvalsInbox = '/approvals/inbox';
  static const String approvalsInboxCount = '/approvals/inbox/count';
  static const String whoIsAway = '/calendar';
  static const String orgChart = '/org-chart';

  static const String notifications = '/me/notifications';
  static const String notificationsRead = '/me/notifications/read';
  static const String crmReports = '/crm/reports';
  static const String logout = "/auth/logout";

  static String leaveRequestCancel(String id) => "/leave/requests/$id/cancel";
  static String attendanceRequestCancel(String id) => "/attendance-requests/$id/cancel";
  static String leaveRequestApprove(String id) => "/leave/requests/$id/approve";
  static String leaveRequestReject(String id) => "/leave/requests/$id/reject";
  static String approvalApprove(String id) => '/approvals/$id/approve';
  static String approvalReject(String id) => '/approvals/$id/reject';

  static String helpdeskCategoryById(String id) => "/helpdesk/categories/$id";
  static String helpdeskTicketById(String id) => '$helpdeskTickets/$id';
  static String helpdeskTicketComments(String id) => '$helpdeskTickets/$id/comments';
  static String helpdeskTicketRespond(String id) => '$helpdeskTickets/$id/respond';
  static String holidayById(String id) => "/holidays/$id";
}
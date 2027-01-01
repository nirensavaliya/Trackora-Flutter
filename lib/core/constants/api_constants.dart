class ApiConstants {
  static const String baseurl = "https://crm.200.97.163.242.sslip.io/api";

  static const String login = "/auth/login";
  static const String myLanguage = '/me/language';
  static const String generateAccessToken = "/auth/generate-access-token";
  static const String dashboard = "/reports/dashboard";
  static const String homeDashboard = "/dashboard";
  static const String registerTenant = "/auth/register-tenant";
  static const String forgetPassword = "/auth/forget-password";
  static const String changePassword = '/auth/change-password';
  static const String resetPassword = '/auth/reset-password';
  static const String tasks = "/tasks";
  static const String earnings = "/earnings";
  static const String overtime = "/earnings/overtime";
  static const String overtimeRules = '/policies/overtime/rules';
  static const String faceRegister = "/face/register";
  static const String punchIn = "/attendance/punch-in";
  static const String punchOut = "/attendance/punch-out";
  static const String attendanceToday = "/attendance/today";
  static const String leaveTypes = "/leave/types";
  static const String leaveRequests = "/leave/requests";
  static const String getEmployees = "/employees";
  static const String bulkEmployees = '/bulk/employees';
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
  static const String companySettings = "/company-settings";
  static const String branchStates = "/branches/states";
  static const String attendance = "/attendance";
  static const String attendanceManual = "/attendance/manual";
  static String attendanceById(String id) => "/attendance/$id";
  static const String employees = "/employees";
  static const String nextEmployeeCode = "/employees/next-code";
  static const String skillTypes = '$baseurl/ref/skill_type';
  static const String businessUnits = '$baseurl/ref/business_unit';
  static const String costCenters = '$baseurl/ref/cost_center';
  static const String subDepartments = '$baseurl/ref/sub_department';
  static const String workerTypes = '$baseurl/ref/worker_type';
  static const String employmentTypes = '/ref/employment-types';
  static const String deals = "/deals";
  static const String myProfile = "/me/basic-details";
  static const String myAddress = "/me/address";
  static const String locationCountries = "/locations/country";
  static String locationStates(String countryId) =>
      "/locations/state/$countryId";
  static String locationCities(String stateId) => "/locations/city/$stateId";
  static const String financePaymentDetails = "/me/finance/payment-details";
  static const String financeStatutoryDetails = "/me/finance/statutory-details";
  static const String financeSalarySetupTimeline =
      "/me/finance/salary-setup/timeline";
  static const String financeSalarySlipList = "/me/finance/salary-slip/list";
  static const String financeOfficialSalarySlip =
      "/me/finance/salary-slip/official_salary_slip";
  static const String taxDeclarations = "/me/tax-declarations";
  static const String taxDeclarationProof = "/me/tax-declarations/proof";
  static const String form16 = "/me/form-16";
  static const String previousEmployment =
      "/me/tax-declarations/previous-employment";
  static const String employeePreviousEmployment =
      "/tax-declarations/previous-employment";
  static const String loans = "/loans";
  static const String payrollOpeningBalances = "/payroll/opening-balances";

  static const String organizationDocument = "/me/organization-document";
  static const String organizationDocumentList =
      "/me/organization-document/list";
  static const String orgDocuments = '/org-documents';
  static const String orgDocumentFolders = '/org-documents/folders';
  static String orgDocumentFolderById(String id) => '/org-documents/folders/$id';
  static String orgDocumentById(String id) => '/org-documents/$id';
  static const String upload = "/aws/upload";
  static const String helpdeskTickets = "/helpdesk/tickets";
  static const String helpdeskAgents = "/helpdesk/agents";
  static const String helpdeskCategories = "/helpdesk/categories";
  static const String helpdeskAttachments = "/helpdesk/attachments";
  static const String expenseReceipts = "/expenses/receipts";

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
  static const String expenseMyLimits = "/expenses/my-limits";
  static const String expenseItems = "/expenses/items";
  static const String expenseItemsClaim = "/expenses/items/claim";
  static const String expenseAdvances = "/expenses/advances";
  static String expenseItemById(String id) => "$expenseItems/$id";
  static String expenseAdvanceCancel(String id) => "$expenseAdvances/$id/cancel";
  static const String expenseApprovalClaims = "/expense-center/approvals/claims";

  static const String attendanceCalendar = '/attendance/calendar';
  static const String optionalHolidaysMine = '/holidays/optional/mine';
  static const String team = '/team';
  static const String roster = '/roster';
  static const String shifts = '/shifts';
  static const String attendanceRequests = '/attendance-requests';
  static const String approvalsInbox = '/approvals/inbox';
  static const String approvalsInboxCount = '/approvals/inbox/count';
  static const String whoIsAway = '/calendar';
  static const String orgChart = '/org-chart';
  static const String personalInformation = '/me/personal-information';
  static const String relationOptions = '/settings/relation/options';
  static const String emergencyContact = '/me/emergency-contact';
  static const String educationDetail = '/me/education-detail';
  static const String educationDetailList = '/me/education-detail/list';
  static const String pastWorkEmployment = '/me/past-work-employment';
  static const String pastWorkEmploymentList = '/me/past-work-employment/list';
  static const String insuranceDetails = '/me/insurance-details';
  static const String insuranceDetailsList = '/me/insurance-details/list';
  static String insuranceDetailsById(String id) => '$insuranceDetails/$id';
  static const String organizationDetails = '/me/organization-details';
  static const String postDetails = '/me/post-details';
  static const String schemeDetails = '/me/scheme-details';
  static const String shiftPatternDetails = '/me/shift-pattern-details';
  static const String payrollTemplates = '$baseurl/payroll/templates';
  static const String familyList = '/me/family-details/list';
  static const String familyDetails = '/me/family-details';
  static const String relativeList = '/me/relative-details/list';
  static const String relativeDetails = '/me/relative-details';
  static const String referenceDetail = '/me/reference-detail';
  static const String exits = '/exit';
  static const String exitResignations = '/exit/resignations';
  static const String exitSettings = '/exit/settings';
  static const String startExit = '/exit/start';
  static const String exitReasons = '/exit/reasons';
  static String exitReasonById(String id) => '$exitReasons/$id';
  static String exitRevert(String employeeId) => '/exit/$employeeId/revert';
  static String exitRejoin(String employeeId) => '/exit/$employeeId/rejoin';
  static String exitLockFullFinal(String employeeId) =>
      '/exit/full-final/$employeeId/lock';
  static String exitFullFinalPdf(String employeeId) =>
      '/exit/full-final/$employeeId/pdf';
  static const String designations = '/designations';
  static const String grades = '/grades';
  static const String weeklyOffPatterns = '/weekly-off-patterns';
  static const String attendancePolicies = '/attendance-policies';
  static const String penaltyRules = '/penalty-rules'; // new
  static const String shiftRules = '/shift-rules'; // new
  // Shift detail endpoints
  static String shiftEmployees(String id) => '$shifts/$id/employees';
  static String shiftRule(String id) => '$shifts/$id/rule';
  static String shiftVersions(String id) => '$shifts/$id/versions';
  static const String shiftPatterns = '/shift-patterns';

  static const String attendancePolicyAssignments =
      '/attendance-policies/assignments';
  static const String branches = '/branches';
  static const String leavePolicies = '/leave-policies';
  static const String leavePlans = '$baseurl/leave-plans';
  static const String payrollComponents = '/payroll/components';
  static const String letterTemplates = '/letters/templates';
  static const String letterPlaceholders = '/letters/placeholders';
  static const String customFields = '/custom-fields';
  static const String roles = '/roles';
  static const String departments = '/departments';

  static const String onboardingTasks = '/onboarding/tasks';
  static const String assets = "/assets";
  static String exitFullFinal(String employeeId) =>
      '/exit/full-final/$employeeId';
  static String assetById(String id) => "$assets/$id";
  static String assetAssign(String id) => "$assets/$id/assign";
  static String assetReturn(String id) => "$assets/$id/return";

  static const String notifications = '/me/notifications';
  static const String notificationsRead = '/me/notifications/read';
  static const String crmReports = '/crm/reports';
  static const String logout = "/auth/logout";

  static String leaveRequestCancel(String id) => "/leave/requests/$id/cancel";
  static String attendanceRequestCancel(String id) =>
      "/attendance-requests/$id/cancel";
  static String leaveRequestApprove(String id) => "/leave/requests/$id/approve";
  static String leaveRequestReject(String id) => "/leave/requests/$id/reject";
  static String approvalApprove(String id) => '/approvals/$id/approve';
  static String approvalReject(String id) => '/approvals/$id/reject';

  static String helpdeskCategoryById(String id) => "/helpdesk/categories/$id";
  static String helpdeskTicketById(String id) => '$helpdeskTickets/$id';
  static const String helpdeskCenterTickets = "/helpdesk-center/tickets";
  static String helpdeskTicketComments(String id) =>
      '$helpdeskTickets/$id/comments';
  static String helpdeskTicketRespond(String id) =>
      '$helpdeskTickets/$id/respond';
  static const String holidayGroups = '/holidays/groups';
  static String holidayById(String id) => "/holidays/$id";
  static String holidaySelect(String id) => "/holidays/$id/select";

  static String employeeLetter(String employeeId) =>
      "/employee-management/employee/$employeeId/letter";
  static String employeeLetterList(String employeeId) =>
      "/employee-management/employee/$employeeId/letter/list";
  static String employeeLetterFile(String employeeId, String letterId) =>
      "/employee-management/employee/$employeeId/letter/$letterId";
  static String employeeDocumentOptions(String employeeId) =>
      "/employee-management/employee/$employeeId/document/options";
  static String employeeDocument(String employeeId) =>
      "/employee-management/employee/$employeeId/document";
  static String employeeDocumentById(String employeeId, String documentId) =>
      "/employee-management/employee/$employeeId/document/$documentId";
  static String employeeDocumentList(String employeeId) =>
      "/employee-management/employee/$employeeId/document/list";
  static String organizationDocumentAction(String id) =>
      "/me/organization-document/$id/employee-action";
  static String pastWorkEmploymentById(String id) =>
      '/me/past-work-employment/$id';
  static String educationDetailById(String id) => '/me/education-detail/$id';
  static String familyDetail(String id) => '$familyDetails/$id';
  static String relativeDetail(String id) => '$relativeDetails/$id';
}

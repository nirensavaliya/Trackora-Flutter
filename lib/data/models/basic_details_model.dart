class BasicDetailsModel {
  final String? employeeCode;
  final String? punchCode;
  final String? title;
  final String? firstName;
  final String? middleName;
  final String? lastName;
  final String? nickName;
  final String? companyId;
  final String? departmentId;
  final String? departmentName;
  final String? subDepartmentName;
  final String? designationId;
  final String? designationName;
  final String? dateOfBirth;
  final String? gender;
  final String? joiningDate;
  final String? onBookJoiningDate;
  final String? confirmationDate;
  final String? email;
  final String? mobileNo;
  final String? alternateMobileNo;
  final String? reportingManagerId;
  final String? reportingManagerName;
  final String? reportingManagerAvatar;
  final String? accountStatus;
  final String? employeeStatus;
  final String? workTypeName;
  final String? contractEndDate;
  final String? contractRegisterNumber;
  final String? contractNumber;
  final String? contractStatus;
  final String? avatar;
  final String? genEmployeeFullName;
  final int? noticePeriodDays;
  final bool? isDocumentsVerified;
  final bool? isExitRequestExists;

  BasicDetailsModel({
    this.employeeCode,
    this.punchCode,
    this.title,
    this.firstName,
    this.middleName,
    this.lastName,
    this.nickName,
    this.companyId,
    this.departmentId,
    this.departmentName,
    this.subDepartmentName,
    this.designationId,
    this.designationName,
    this.dateOfBirth,
    this.gender,
    this.joiningDate,
    this.onBookJoiningDate,
    this.confirmationDate,
    this.email,
    this.mobileNo,
    this.alternateMobileNo,
    this.reportingManagerId,
    this.reportingManagerName,
    this.reportingManagerAvatar,
    this.accountStatus,
    this.employeeStatus,
    this.workTypeName,
    this.contractEndDate,
    this.contractRegisterNumber,
    this.contractNumber,
    this.contractStatus,
    this.avatar,
    this.genEmployeeFullName,
    this.noticePeriodDays,
    this.isDocumentsVerified,
    this.isExitRequestExists,
  });

  factory BasicDetailsModel.fromJson(Map<String, dynamic> json) {
    return BasicDetailsModel(
      employeeCode: json['employee_code']?.toString(),
      punchCode: json['punch_code']?.toString(),
      title: json['title']?.toString(),
      firstName: json['first_name']?.toString(),
      middleName: json['middle_name']?.toString(),
      lastName: json['last_name']?.toString(),
      nickName: json['nick_name']?.toString(),
      companyId: json['company_id']?.toString(),
      departmentId: json['department_id']?.toString(),
      departmentName: json['department_name']?.toString(),
      subDepartmentName: json['sub_department_name']?.toString(),
      designationId: json['designation_id']?.toString(),
      designationName: json['designation_name']?.toString(),
      dateOfBirth: json['date_of_birth']?.toString(),
      gender: json['gender']?.toString(),
      joiningDate: json['joining_date']?.toString(),
      onBookJoiningDate: json['on_book_joining_date']?.toString(),
      confirmationDate: json['confirmation_date']?.toString(),
      email: json['email']?.toString(),
      mobileNo: json['mobile_no']?.toString(),
      alternateMobileNo: json['alternate_mobile_no']?.toString(),
      reportingManagerId: json['reporting_manager_id']?.toString(),
      reportingManagerName: json['reporting_manager_name']?.toString(),
      reportingManagerAvatar: json['reporting_manager_avatar']?.toString(),
      accountStatus: json['account_status']?.toString(),
      employeeStatus: json['employee_status']?.toString(),
      workTypeName: json['work_type_name']?.toString(),
      contractEndDate: json['contract_end_date']?.toString(),
      contractRegisterNumber: json['contract_register_number']?.toString(),
      contractNumber: json['contract_number']?.toString(),
      contractStatus: json['contract_status']?.toString(),
      avatar: json['avatar']?.toString(),
      genEmployeeFullName: json['gen_employee_full_name']?.toString(),
      noticePeriodDays: json['notice_period_days'] as int?,
      isDocumentsVerified: json['is_documents_verified'] as bool?,
      isExitRequestExists: json['is_exit_request_exists'] as bool?,
    );
  }

  Map<String, dynamic> toJson() => {
    'employee_code': employeeCode,
    'punch_code': punchCode,
    'title': title,
    'first_name': firstName,
    'middle_name': middleName,
    'last_name': lastName,
    'nick_name': nickName,
    'company_id': companyId,
    'department_id': departmentId,
    'department_name': departmentName,
    'sub_department_name': subDepartmentName,
    'designation_id': designationId,
    'designation_name': designationName,
    'date_of_birth': dateOfBirth,
    'gender': gender,
    'joining_date': joiningDate,
    'on_book_joining_date': onBookJoiningDate,
    'confirmation_date': confirmationDate,
    'email': email,
    'mobile_no': mobileNo,
    'alternate_mobile_no': alternateMobileNo,
    'reporting_manager_id': reportingManagerId,
    'reporting_manager_name': reportingManagerName,
    'reporting_manager_avatar': reportingManagerAvatar,
    'account_status': accountStatus,
    'employee_status': employeeStatus,
    'work_type_name': workTypeName,
    'contract_end_date': contractEndDate,
    'contract_register_number': contractRegisterNumber,
    'contract_number': contractNumber,
    'contract_status': contractStatus,
    'avatar': avatar,
    'gen_employee_full_name': genEmployeeFullName,
    'notice_period_days': noticePeriodDays,
    'is_documents_verified': isDocumentsVerified,
    'is_exit_request_exists': isExitRequestExists,
  };
}
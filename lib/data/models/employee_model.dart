class EmployeeResponse {
  final bool? success;
  final List<Employee>? data;

  EmployeeResponse({
    this.success,
    this.data,
  });

  factory EmployeeResponse.fromJson(Map<String, dynamic> json) {
    return EmployeeResponse(
      success: json['success'],
      data: json['data'] != null
          ? List<Employee>.from(
        json['data'].map((x) => Employee.fromJson(x)),
      )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'data': data?.map((x) => x.toJson()).toList(),
    };
  }
}

class Employee {
  final String? id;
  final String? employeeCode;
  final DateTime? joinDate;
  final num? monthlySalary;
  final bool? pfEnabled;
  final num? pfPercent;
  final bool? taxEnabled;
  final num? taxPercent;
  final bool? employeeTaxEnabled;
  final num? employeeTaxAmount;
  final bool? overtimeEnabled;
  final num? overtimeRatePerHour;
  final bool? bonusEnabled;
  final num? bonusAmount;
  final DateTime? faceRegisteredAt;
  final String? userId;
  final String? departmentId;
  final String? tenantId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final EmployeeUser? user;
  final Department? department;
  final String? designation;
  final String? branchName;
  final String? mobile;
  final bool? faceRegistered;
  // fields
  final String? punchCode, businessUnitName, subDepartmentName, workerTypeName,
      grade, reportingManager, aadhaarLast4, pan, status;
  final DateTime? dateOfBirth;
  final int documentsUploaded, documentsApproved;

  Employee({
    this.id,
    this.employeeCode,
    this.joinDate,
    this.monthlySalary,
    this.pfEnabled,
    this.pfPercent,
    this.taxEnabled,
    this.taxPercent,
    this.employeeTaxEnabled,
    this.employeeTaxAmount,
    this.overtimeEnabled,
    this.overtimeRatePerHour,
    this.bonusEnabled,
    this.bonusAmount,
    this.faceRegisteredAt,
    this.userId,
    this.departmentId,
    this.tenantId,
    this.createdAt,
    this.updatedAt,
    this.user,
    this.department,
    this.designation,
    this.branchName,
    this.mobile,
    this.faceRegistered,
    // constructor
    this.punchCode,
    this.businessUnitName,
    this.subDepartmentName,
    this.workerTypeName,
    this.grade,
    this.reportingManager,
    this.aadhaarLast4,
    this.pan,
    this.status,
    this.dateOfBirth,
    this.documentsUploaded = 0,
    this.documentsApproved = 0,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'],
      employeeCode: json['employeeCode'],
      joinDate: json['joinDate'] != null
          ? DateTime.tryParse(json['joinDate'])
          : null,
      monthlySalary: json['monthlySalary'],
      pfEnabled: json['pfEnabled'],
      pfPercent: json['pfPercent'],
      taxEnabled: json['taxEnabled'],
      taxPercent: json['taxPercent'],
      employeeTaxEnabled: json['employeeTaxEnabled'],
      employeeTaxAmount: json['employeeTaxAmount'],
      overtimeEnabled: json['overtimeEnabled'],
      overtimeRatePerHour: json['overtimeRatePerHour'],
      bonusEnabled: json['bonusEnabled'],
      bonusAmount: json['bonusAmount'],
      faceRegisteredAt: json['faceRegisteredAt'] != null
          ? DateTime.tryParse(json['faceRegisteredAt'])
          : null,
      userId: json['userId'],
      departmentId: json['departmentId'],
      tenantId: json['tenantId'],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : null,
      user: json['user'] != null
          ? EmployeeUser.fromJson(json['user'])
          : null,
      department: json['department'] != null
          ? Department.fromJson(json['department'])
          : null,
      designation: _readName(json['designation']),
      branchName: _readName(json['branch']),
      mobile: (json['mobile'] ?? json['phone'] ?? json['user']?['phone'])?.toString(),
      faceRegistered: json['faceRegistered'],
      punchCode: json['punchCode']?.toString(),
      businessUnitName: _readName(json['businessUnitName'] ?? json['businessUnit']),
      subDepartmentName: _readName(json['subDepartmentName'] ?? json['subDepartment']),
      workerTypeName: _readName(json['workerTypeName'] ?? json['workerType']),
      grade: _readName(json['grade']),
      reportingManager: _readName(
          json['reportingManager']?['user'] ?? json['reportingManager']),
      aadhaarLast4: json['aadhaarLast4']?.toString(),
      pan: json['pan']?.toString(),
      status: json['status'],
      dateOfBirth: DateTime.tryParse(json['dateOfBirth'] ?? ''),
      documentsUploaded: json['documents']?['uploaded'] ?? 0,
      documentsApproved: json['documents']?['approved'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeCode': employeeCode,
      'joinDate': joinDate?.toIso8601String(),
      'monthlySalary': monthlySalary,
      'pfEnabled': pfEnabled,
      'pfPercent': pfPercent,
      'taxEnabled': taxEnabled,
      'taxPercent': taxPercent,
      'employeeTaxEnabled': employeeTaxEnabled,
      'employeeTaxAmount': employeeTaxAmount,
      'overtimeEnabled': overtimeEnabled,
      'overtimeRatePerHour': overtimeRatePerHour,
      'bonusEnabled': bonusEnabled,
      'bonusAmount': bonusAmount,
      'faceRegisteredAt': faceRegisteredAt?.toIso8601String(),
      'userId': userId,
      'departmentId': departmentId,
      'tenantId': tenantId,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'user': user?.toJson(),
      'department': department?.toJson(),
      'designation': designation,
      'branch': branchName,
      'mobile': mobile,
      'faceRegistered': faceRegistered,
      'punchCode': punchCode,
      'businessUnitName': businessUnitName,
      'subDepartmentName': subDepartmentName,
      'workerTypeName': workerTypeName,
      'grade': grade,
      'reportingManager':
      reportingManager == null ? null : {'name': reportingManager},
      'aadhaarLast4': aadhaarLast4,
      'pan': pan,
      'status': status,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'documents': {
        'uploaded': documentsUploaded,
        'approved': documentsApproved,
      },
    };
  }
  static String? _readName(dynamic value) {
    final raw = value is Map
        ? value['name'] ?? value['title'] ?? value['label'] ?? value['code']
        : value;
    final text = raw?.toString().trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}

class EmployeeUser {
  final String? id;
  final String? name;
  final String? email;
  final String? role;
  final bool? isActive;

  EmployeeUser({
    this.id,
    this.name,
    this.email,
    this.role,
    this.isActive,
  });

  factory EmployeeUser.fromJson(Map<String, dynamic> json) {
    return EmployeeUser(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      role: json['role'],
      isActive: json['isActive'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'isActive': isActive,
    };
  }
}

class Department {
  final String? id;
  final String? name;

  Department({
    this.id,
    this.name,
  });

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      id: json['id'],
      name: json['name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}
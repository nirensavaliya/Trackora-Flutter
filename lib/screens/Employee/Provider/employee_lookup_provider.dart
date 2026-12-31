import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/DepartmentModel.dart';
import 'package:trackora/data/models/employee_model.dart' show EmployeeResponse;
// Apne actual file names ke hisaab se paths check karein.
import 'package:trackora/data/models/branch_model.dart';
import 'package:trackora/data/models/designation_model.dart';
import 'package:trackora/data/models/grade_model.dart';
import 'package:trackora/data/models/shift_model.dart';
import 'package:trackora/data/models/weekly_off_model.dart';
import 'package:trackora/data/models/attendance_policy_model.dart';

enum Lookup {
  // (API path, POST body key). ref/ wale kinds Swagger se verify karein.
  businessUnit(ApiConstants.businessUnits, 'businessUnitId'),
  branch(ApiConstants.branches, 'branchId'),
  costCenter(ApiConstants.costCenters, 'costCenterId'),
  department(ApiConstants.department, 'departmentId'),
  subDepartment(ApiConstants.subDepartments, 'subDepartmentId'),
  designation(ApiConstants.designations, 'designationId'),
  grade(ApiConstants.grades, 'gradeId'),
  workerType(ApiConstants.workerTypes, 'workerTypeId'),
  skillType(ApiConstants.skillTypes, 'skillType'),
  reportingManager(ApiConstants.employees, 'reportingManagerId'),
  shift(ApiConstants.shifts, null),
  shiftRule(ApiConstants.shiftRules, 'shiftRuleId'),
  weeklyOff(ApiConstants.weeklyOffPatterns, null),
  attendancePolicy(ApiConstants.attendancePolicies, null),
  attendancePenaltyRule(ApiConstants.penaltyRules, 'attendancePenaltyRuleId'),
  overtimeRule(ApiConstants.overtimeRules, null),
  leavePlan(ApiConstants.leavePlans, 'leavePlanId'),
  holidayGroup(ApiConstants.holidayGroups, 'holidayGroupId');

  const Lookup(this.path, this.bodyKey);
  final String path;
  final String? bodyKey;
}

class LookupOption {
  const LookupOption(
    this.id,
    this.label, {
    this.isDefault = false,
    this.departmentId,
  });

  final String id;
  final String label;
  final bool isDefault;
  final String? departmentId; // sirf sub-department ke liye
}

class EmployeeLookupProvider extends ChangeNotifier {
  final Map<Lookup, List<LookupOption>> _options = {};
  final Map<Lookup, String?> selected = {};
  final Set<Lookup> failed = {};
  bool isLoading = false;

  List<LookupOption> options(Lookup type) {
    final list = _options[type] ?? const <LookupOption>[];
    if (type != Lookup.subDepartment) return list;
    return list
        .where((o) => o.departmentId == selected[Lookup.department])
        .toList();
  }

  Future<void> loadAll() async {
    isLoading = true;
    failed.clear();
    selected.clear();
    notifyListeners();
    await Future.wait(Lookup.values.map(_load));
    isLoading = false;
    notifyListeners();
  }

  void select(Lookup type, String? id) {
    selected[type] = id;
    if (type == Lookup.department) selected[Lookup.subDepartment] = null;
    notifyListeners();
  }

  /// createEmployee() ki body me `...lookups.toBody()` add karein.
  Map<String, String> toBody() => {
    for (final type in Lookup.values)
      if (type.bodyKey != null && selected[type] != null)
        type.bodyKey!: selected[type]!,
  };

  Future<void> _load(Lookup type) async {
    try {
      final base = ApiConstants.employees.replaceFirst(
        RegExp(r'employees$'),
        '',
      );
      final token = GetStorageData.readString(GetStorageData.token) ?? '';
      final response = await ApiService().getRequest(
        type.path,
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode != 200) {
        throw Exception('Status ${response.statusCode}');
      }

      // data list ho sakta hai, ya paginated {items: []}
      final data = response.data['data'];
      final List raw = data is Map ? data['items'] as List : data as List;
      final list = raw
          .map((e) => _parse(type, Map<String, dynamic>.from(e as Map)))
          .whereType<LookupOption>()
          .toList();
      _options[type] = list;

      for (final option in list) {
        if (option.isDefault) selected[type] ??= option.id;
      }
    } catch (e) {
      debugPrint('LOOKUP ${type.name} ERROR = $e');
      _options[type] = [];
      failed.add(type);
    }
  }

  LookupOption? _parse(Lookup type, Map<String, dynamic> json) {
    switch (type) {
      case Lookup.branch:
        final b = Branch.fromJson(json);
        return b.isActive
            ? LookupOption(b.id, b.name, isDefault: b.isDefault)
            : null;
      case Lookup.department:
        final d = Department.fromJson(json);
        return LookupOption(d.id ?? '', d.name ?? '');
      case Lookup.designation:
        final d = Designation.fromJson(json);
        return LookupOption(d.id, d.name);
      case Lookup.grade:
        final g = Grade.fromJson(json);
        return LookupOption(g.id, g.name);
      case Lookup.shift:
        final s = Shift.fromJson(json);
        return s.isActive
            ? LookupOption(
                s.id,
                '${s.name} (${s.startTime} - ${s.endTime})',
                isDefault: s.isDefault,
              )
            : null;
      case Lookup.weeklyOff:
        final w = WeeklyOffPattern.fromJson(json);
        return LookupOption(
          w.id,
          '${w.name} · ${describeRules(w.rules)}',
          isDefault: w.isDefault,
        );
      case Lookup.attendancePolicy:
        final p = AttendancePolicy.fromJson(json);
        return LookupOption(p.id, p.name, isDefault: p.isDefault);
      case Lookup.reportingManager:
        final e = EmployeeResponse.fromJson({
          'data': [json],
        }).data!.first;
        return LookupOption(
          e.id ?? '',
          '${e.user?.name ?? '-'} · ${e.employeeCode ?? ''}',
        );
      case Lookup.skillType:
        // POST me skillType string hai, isliye name hi value hai.
        final name = json['name']?.toString() ?? '';
        return LookupOption(name, name);
      default:
        return LookupOption(
          json['id']?.toString() ?? '',
          json['name']?.toString() ?? '',
          isDefault: json['isDefault'] == true,
          departmentId: json['parentId']?.toString(),
        );
    }
  }

  Future<String?> fetchNextCode() async {
    try {
      final token = GetStorageData.readString(GetStorageData.token) ?? '';
      final response = await ApiService().getRequest(
        ApiConstants.nextEmployeeCode,
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode != 200) return null;
      return response.data['data']?['code']?.toString();
    } catch (e) {
      debugPrint('NEXT CODE ERROR = $e');
      return null;
    }
  }
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

String _str(dynamic v) => v?.toString().trim() ?? '';

num _num(dynamic v) => num.tryParse(_str(v)) ?? 0;

String _personName(dynamic v) {
  if (v is Map) {
    return _str(
      v['name'] ?? v['approver_name'] ?? v['employee_name'] ?? v['action_by'],
    );
  }
  return _str(v);
}

class SalaryComponent {
  const SalaryComponent({required this.name, required this.value});

  final String name;
  final num value;
}

class SalaryRevision {
  const SalaryRevision({
    required this.effectiveFrom,
    required this.revisionStatus,
    required this.requestStatus,
    required this.calculationType,
    required this.paySchedule,
    required this.actualSalary,
    required this.bankSalary,
    required this.structureName,
    required this.structureInterval,
    required this.components,
    required this.ptApplicable,
    required this.tdsApplicable,
    required this.lwfApplicable,
    required this.esicApplicable,
    required this.pfApplicable,
    required this.pfGroup,
    required this.pfJoinDate,
    required this.esicGroup,
    required this.esicJoinDate,
    required this.tdsCycle,
    required this.nextApprovers,
    required this.lastAction,
  });

  final String effectiveFrom;
  final String revisionStatus;
  final String requestStatus;
  final String calculationType;
  final String paySchedule;
  final num actualSalary;
  final num bankSalary;
  final String structureName;
  final String structureInterval;
  final List<SalaryComponent> components;
  final bool ptApplicable;
  final bool tdsApplicable;
  final bool lwfApplicable;
  final bool esicApplicable;
  final bool pfApplicable;
  final String pfGroup;
  final String pfJoinDate;
  final String esicGroup;
  final String esicJoinDate;
  final String tdsCycle;
  final List<String> nextApprovers;
  final String lastAction;

  bool get isCurrent => revisionStatus == 'current';

  factory SalaryRevision.fromJson(Map<String, dynamic> json) {
    final setup = _map(json['salary_setup']);
    final details = _map(json['salary_details']);
    final statutory = _map(json['salary_statutory_details']);
    final allocations = details['salary_component_allocations'];
    final approvers = json['next_approvers'];
    final last = json['last_action_detail'];

    return SalaryRevision(
      effectiveFrom: _str(json['effective_from']),
      revisionStatus: _str(json['salary_revision_status']),
      requestStatus: _str(json['request_status']),
      calculationType: _str(setup['salary_calculation_type']),
      paySchedule: _str(setup['pay_schedule_group_name']),
      actualSalary: _num(setup['actual_salary']),
      bankSalary: _num(details['bank_salary']),
      structureName: _str(details['salary_structure_name']),
      structureInterval: _str(details['salary_structure_interval']),
      components: allocations is List
          ? allocations.whereType<Map>().map((e) {
        return SalaryComponent(
          name: _str(e['salary_structure_component_allocation_name']),
          value: _num(e['salary_component_value']),
        );
      }).toList()
          : const [],
      ptApplicable: statutory['pt_applicable'] == true,
      tdsApplicable: statutory['tds_applicable'] == true,
      lwfApplicable: statutory['lwf_applicable'] == true,
      esicApplicable: statutory['esic_applicable'] == true,
      pfApplicable: statutory['pf_applicable'] == true,
      pfGroup: _str(statutory['epf_group_name']),
      pfJoinDate: _str(statutory['pf_joining_date']),
      esicGroup: _str(statutory['esic_group_name']),
      esicJoinDate: _str(statutory['esic_joining_date']),
      tdsCycle: _str(statutory['tds_deduction_cycle']),
      nextApprovers: approvers is List
          ? approvers.map(_personName).where((e) => e.isNotEmpty).toList()
          : const [],
      lastAction: _personName(last),
    );
  }
}
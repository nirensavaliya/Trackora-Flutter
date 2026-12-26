import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/attendance_policy_model.dart';
import 'package:trackora/screens/company_setting/providers/attendanc_policy_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class AttendancePolicyAssignDialog extends StatefulWidget {
  const AttendancePolicyAssignDialog({
    super.key,
    required this.provider,
    required this.policy,
  });

  final AttendancePolicyProvider provider;
  final AttendancePolicy policy;

  @override
  State<AttendancePolicyAssignDialog> createState() =>
      _AttendancePolicyAssignDialogState();
}

class _AttendancePolicyAssignDialogState
    extends State<AttendancePolicyAssignDialog> {
  final _filter = TextEditingController();
  final _branchIds = <String>{};
  final _employeeIds = <String>{};
  bool _ready = false;

  AttendancePolicyProvider get _p => widget.provider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _p.loadAssignOptions();
    if (!mounted) return;
    _branchIds.clear();
    _employeeIds.clear();
    if (_p.assignError == null) {
      for (final branch in _p.branches) {
        if (branch.attendancePolicyId == widget.policy.id) {
          _branchIds.add(branch.id);
        }
      }
      for (final employee in _p.employees) {
        if (employee.attendancePolicyId == widget.policy.id) {
          _employeeIds.add(employee.id);
        }
      }
    }
    setState(() => _ready = true);
  }

  List<PolicyEmployeeOption> get _visibleEmployees {
    final query = _filter.text.trim().toLowerCase();
    if (query.isEmpty) return _p.employees;
    return _p.employees.where((employee) {
      return employee.name.toLowerCase().contains(query) ||
          employee.code.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _assign() async {
    if (_p.isAssigning) return;
    if (_branchIds.isEmpty && _employeeIds.isEmpty) {
      Fluttertoast.showToast(
        msg: 'Select a branch or employee',
        backgroundColor: AppColors.danger,
        textColor: Colors.white,
      );
      return;
    }

    final error = await _p.assign(
      policyId: widget.policy.id,
      branchIds: _branchIds.toList(),
      employeeIds: _employeeIds.toList(),
    );
    if (!mounted) return;
    if (error != null) {
      Fluttertoast.showToast(
        msg: error,
        backgroundColor: AppColors.danger,
        textColor: Colors.white,
      );
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _p,
      builder: (context, _) {
        return PopScope(
          canPop: !_p.isAssigning,
          child: Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460, maxHeight: 640),
              child: Stack(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 8, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Assign ${widget.policy.name}',
                                style: TextStyle(
                                  fontFamily: FontFamily.poppinsBold,
                                  fontSize: 18,
                                  color: Color(0xFF1F2A30),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _p.isAssigning
                                  ? null
                                  : () => Navigator.pop(context, false),
                              icon: const Icon(Icons.close_rounded, size: 22),
                              color: AppColors.textGrey,
                            ),
                          ],
                        ),
                      ),
                      if (_ready && _p.assignError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                          child: Column(
                            children: [
                              Text(
                                _p.assignError!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: FontFamily.poppinsMedium,
                                  fontSize: 13,
                                  color: AppColors.danger,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  setState(() => _ready = false);
                                  _load();
                                },
                                child: Text(
                                  'Try again',
                                  style: TextStyle(
                                    fontFamily: FontFamily.poppinsSemiBold,
                                    color: AppColors.appColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (_ready)
                        Flexible(child: _body())
                      else
                        const SizedBox(height: 180),
                      if (_ready && _p.assignError == null) _buttons(),
                    ],
                  ),
                  if (!_ready || _p.isLoadingAssign || _p.isAssigning)
                    const Positioned.fill(child: AppLoaderOverlay()),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _body() {
    final employees = _visibleEmployees;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Branches',
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 13,
              color: Color(0xFF1F2A30),
            ),
          ),
          const SizedBox(height: 6),
          if (_p.branches.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'No branches found',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  fontSize: 13,
                  color: AppColors.textGrey,
                ),
              ),
            )
          else
            for (final branch in _p.branches)
              _checkRow(
                label: branch.name,
                selected: _branchIds.contains(branch.id),
                onChanged: (selected) {
                  setState(() {
                    if (selected) {
                      _branchIds.add(branch.id);
                    } else {
                      _branchIds.remove(branch.id);
                    }
                  });
                },
              ),
          const SizedBox(height: 12),
          Text(
            'Employees (${_employeeIds.length} picked)',
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 13,
              color: Color(0xFF1F2A30),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _filter,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontFamily: FontFamily.poppinsMedium,
              fontSize: 13,
              color: Color(0xFF1F2A30),
            ),
            decoration: InputDecoration(
              hintText: 'Filter employees',
              hintStyle: const TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 13,
                color: AppColors.textGrey,
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.appColor),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (employees.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No employees found',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsRegular,
                  fontSize: 13,
                  color: AppColors.textGrey,
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: employees.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 52,
                crossAxisSpacing: 4,
              ),
              itemBuilder: (context, index) {
                final employee = employees[index];
                return _checkRow(
                  label: employee.label,
                  selected: _employeeIds.contains(employee.id),
                  onChanged: (selected) {
                    setState(() {
                      if (selected) {
                        _employeeIds.add(employee.id);
                      } else {
                        _employeeIds.remove(employee.id);
                      }
                    });
                  },
                );
              },
            ),
          const SizedBox(height: 8),
          const Text(
            'Picked branches and employees move to this policy.',
            style: TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkRow({
    required String label,
    required bool selected,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      onTap: _p.isAssigning ? null : () => onChanged(!selected),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Checkbox(
                value: selected,
                activeColor: AppColors.appColor,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                onChanged: _p.isAssigning
                    ? null
                    : (value) => onChanged(value ?? false),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsMedium,
                  fontSize: 13,
                  height: 1.25,
                  color: Color(0xFF1F2A30),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buttons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _p.isAssigning
                  ? null
                  : () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.appColor,
                side: const BorderSide(color: AppColors.appColor),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _p.isAssigning ? null : _assign,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.appColor,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Assign',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

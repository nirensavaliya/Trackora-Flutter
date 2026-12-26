import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/role_permission_model.dart';
import '../providers/role_permission_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class RoleView extends StatefulWidget {
  const RoleView({super.key});

  @override
  State<RoleView> createState() => _RoleViewState();
}

class _RoleViewState extends State<RoleView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RoleProvider>().load();
    });
  }

  void _toast(String message, [Color? color]) => Fluttertoast.showToast(
    msg: message,
    backgroundColor: color ?? AppColors.appColor,
    textColor: Colors.white,
  );

  Future<void> _newRole() async {
    final provider = context.read<RoleProvider>()..loadOptions();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RoleDialog(provider: provider),
    );
    if (saved == true) _toast('Role added');
  }

  Future<void> _save() async {
    final message = await context.read<RoleProvider>().saveChanges();
    message == null
        ? _toast('Permissions saved')
        : _toast(message, AppColors.danger);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<RoleProvider>();
    final role = p.selected;
    final groups = <String, List<PermissionModel>>{};
    for (final item in p.permissions) {
      groups.putIfAbsent(item.group, () => []).add(item);
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Roles & permissions',
        showAction: false,
        onTap: () {},
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 8, 15, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: p.isLoading || p.isSaving ? null : _newRole,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New role'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.appColor,
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: p.hasChanges && !p.isSaving ? _save : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: Text(p.isSaving ? 'Saving…' : 'Save'),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          if (p.error != null)
            Center(
              child: TextButton(
                onPressed: p.load,
                child: Text('${p.error!}\nTap to retry'),
              ),
            )
          else if (role != null)
            Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(15, 12, 15, 4),
                  child: Row(
                    children: [
                      for (final r in p.roles)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            // * = unsaved changes
                            label: Text(
                              p.isChanged(r.id) ? '${r.name} *' : r.name,
                            ),
                            selected: r.id == role.id,
                            showCheckmark: false,
                            selectedColor: AppColors.appColor,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              fontFamily: FontFamily.poppinsSemiBold,
                              fontSize: 12,
                              color: r.id == role.id
                                  ? Colors.white
                                  : const Color(0xFF1F2A30),
                            ),
                            onSelected: (_) => p.select(r.id),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${role.scopeLabel} · ${role.userCount} user(s)'
                      '${role.locked ? ' · Locked' : ''}',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(15),
                    children: [
                      for (final group in groups.entries)
                        _group(p, role, group.key, group.value),
                    ],
                  ),
                ),
              ],
            ),
          if (p.isSaving || p.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _group(
    RoleProvider p,
    RoleModel role,
    String title,
    List<PermissionModel> list,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 14,
                ),
              ),
            ),
            for (final item in list)
              CheckboxListTile(
                value: p.ticks(role).contains(item.key),
                onChanged: role.locked
                    ? null
                    : (v) => p.toggle(role, item.key, v!),
                activeColor: AppColors.appColor,
                title: Text(
                  item.label,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsMedium,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  item.key,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 11,
                    color: AppColors.textGrey,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class RoleDialog extends StatefulWidget {
  const RoleDialog({super.key, required this.provider});
  final RoleProvider provider;

  @override
  State<RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends State<RoleDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  String? _copyFromId;
  bool _team = false, _self = false;
  final _branchIds = <String>{}, _departmentIds = <String>{};
  RoleProvider get p => widget.provider;

  bool get _wholeCompany =>
      !_team && !_self && _branchIds.isEmpty && _departmentIds.isEmpty;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final message = await p.createRole({
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'permissions': [
        for (final r in p.roles)
          if (r.id == _copyFromId) ...r.permissions,
      ],
      // {} = whole company. Keys web ki POST request se match karein
      'defaultScope': {
        if (_team) 'team': true,
        if (_self) 'self': true,
        if (_branchIds.isNotEmpty) 'branchIds': _branchIds.toList(),
        if (_departmentIds.isNotEmpty) 'departmentIds': _departmentIds.toList(),
      },
    });
    if (!mounted) return;
    if (message == null) {
      Navigator.pop(context, true);
    } else {
      Fluttertoast.showToast(msg: message, backgroundColor: AppColors.danger);
    }
  }

  static const _text = TextStyle(
    fontFamily: FontFamily.poppinsMedium,
    fontSize: 13,
    color: Color(0xFF1F2A30),
  );
  static const _bold = TextStyle(
    fontFamily: FontFamily.poppinsSemiBold,
    fontSize: 13,
    color: Color(0xFF1F2A30),
  );

  InputDecoration get _decoration => InputDecoration(
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColors.appColor),
    ),
  );

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) =>
      CheckboxListTile(
        value: value,
        onChanged: (v) => setState(() => onChanged(v!)),
        title: Text(label, style: _text),
        activeColor: AppColors.appColor,
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
      );

  List<Widget> _options(
    String title,
    List<OptionModel> list,
    Set<String> picked,
  ) => [
    if (list.isNotEmpty) ...[
      const SizedBox(height: 10),
      Text(title, style: _bold),
      for (final o in list)
        _check(
          o.name,
          picked.contains(o.id),
          (v) => v ? picked.add(o.id) : picked.remove(o.id),
        ),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListenableBuilder(
        listenable: p,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('New role', style: _bold.copyWith(fontSize: 17)),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _name,
                  style: _text,
                  decoration: _decoration.copyWith(labelText: 'Name'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  style: _text,
                  decoration: _decoration.copyWith(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                const Text('Start with permissions from', style: _bold),
                const SizedBox(height: 6),
                DropdownButtonFormField<String?>(
                  isExpanded: true,
                  style: _text,
                  dropdownColor: Colors.white,
                  decoration: _decoration,
                  hint: const Text('Nothing (tick them later)', style: _text),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Nothing (tick them later)'),
                    ),
                    for (final r in p.roles)
                      DropdownMenuItem(value: r.id, child: Text(r.name)),
                  ],
                  onChanged: (id) => _copyFromId = id,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Default scope (can be changed per user)',
                  style: _bold,
                ),
                _check('Whole company', _wholeCompany, (v) {
                  if (!v) return;
                  _team = _self = false;
                  _branchIds.clear();
                  _departmentIds.clear();
                }),
                _check('Own team (reports)', _team, (v) => _team = v),
                _check('Self only', _self, (v) => _self = v),
                ..._options('Branches', p.branches, _branchIds),
                ..._options('Departments', p.departments, _departmentIds),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: p.isSaving
                          ? null
                          : () => Navigator.pop(context),
                      child: const Text('Cancel', style: _text),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.appColor,
                      ),
                      onPressed: p.isSaving ? null : _save,
                      child: Text(
                        p.isSaving ? 'Saving…' : 'Save',
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

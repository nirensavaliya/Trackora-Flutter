import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/family_model.dart';
import 'package:trackora/screens/Setting/Provider/family_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

TextStyle _text(
  double size, {
  FontWeight weight = FontWeight.w600,
  Color color = AppColors.title,
}) => TextStyle(
  fontFamily: FontFamily.interFor(weight),
  fontSize: size,
  fontWeight: weight,
  color: color,
);

void _toast(String message, {bool error = false}) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: error ? AppColors.danger : AppColors.appColor,
    textColor: Colors.white,
  );
}

class FamilyView extends StatefulWidget {
  const FamilyView({super.key});

  @override
  State<FamilyView> createState() => _FamilyViewState();
}

class _FamilyViewState extends State<FamilyView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FamilyProvider>().load();
    });
  }

  Future<void> _openDialog([FamilyMember? member]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FamilyDialog(member: member),
    );
    if (saved == true) {
      _toast(member == null ? 'Family member added' : 'Family member updated');
    }
  }

  Future<void> _delete(FamilyMember member) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete family member',
      message: 'Delete ${member.name}? This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (confirmed != true || !mounted) return;
    final error = await context.read<FamilyProvider>().delete(member.id);
    if (!mounted) return;
    _toast(error ?? 'Family member deleted', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    final busy = provider.isLoading || provider.isSaving || provider.isDeleting;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Family',
        showAction: false,
        onTap: null,
      ),
      floatingActionButton: busy || provider.errorMessage != null
          ? null
          : FloatingActionButton.extended(
              onPressed: _openDialog,
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Add member'),
            ),
      body: Stack(
        children: [
          if (provider.errorMessage != null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(provider.errorMessage!, style: _text(14)),
                  TextButton(
                    onPressed: provider.load,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            )
          else if (provider.members.isEmpty && !provider.isLoading)
            Center(
              child: Text(
                'No family members added yet',
                style: _text(13, color: AppColors.muted),
              ),
            )
          else
            ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: provider.members.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _memberCard(provider, provider.members[i]),
            ),
          if (busy) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _memberCard(FamilyProvider provider, FamilyMember m) {
    final details = {
      'Date of birth': m.dob,
      'Gender': m.gender,
      'Blood group': m.bloodGroup,
      'Profession': m.profession,
      'Nationality': m.nationality,
      'Contact': m.contactNo,
      'Address': m.address,
      'Eligible for': [
        if (m.pf) 'PF',
        if (m.esic) 'ESIC',
        if (m.gratuity) 'Gratuity',
      ].join(', '),
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.name, style: _text(16, weight: FontWeight.w800)),
          Text(
            provider.relationName(m.relationId),
            style: _text(13, color: AppColors.appColor),
          ),
          const Divider(height: 24, color: AppColors.border),
          for (final entry in details.entries)
            if (entry.value.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        entry.key,
                        style: _text(12, color: AppColors.muted),
                      ),
                    ),
                    Expanded(child: Text(entry.value, style: _text(12))),
                  ],
                ),
              ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openDialog(m),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.appColor,
                    side: const BorderSide(color: AppColors.appColor),
                    shape: shape,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _delete(m),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    shape: shape,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FamilyDialog extends StatefulWidget {
  const _FamilyDialog({this.member});

  final FamilyMember? member;

  @override
  State<_FamilyDialog> createState() => _FamilyDialogState();
}

class _FamilyDialogState extends State<_FamilyDialog> {
  late final FamilyMember _old = widget.member ?? const FamilyMember();
  late final _name = TextEditingController(text: _old.name);
  late final _blood = TextEditingController(text: _old.bloodGroup);
  late final _profession = TextEditingController(text: _old.profession);
  late final _nationality = TextEditingController(text: _old.nationality);
  late final _address = TextEditingController(text: _old.address);
  late final _contact = TextEditingController(text: _old.contactNo);
  late String _dob = _old.dob;
  late String _gender = _old.gender;
  late String _relation = _old.relationId;
  late bool _pf = _old.pf;
  late bool _esic = _old.esic;
  late bool _gratuity = _old.gratuity;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _name,
      _blood,
      _profession,
      _nationality,
      _address,
      _contact,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_dob) ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _dob = picked.toIso8601String().substring(0, 10));
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _relation.isEmpty) {
      setState(() => _error = 'Enter name and select relation');
      return;
    }
    final error = await context.read<FamilyProvider>().save(
      FamilyMember(
        id: _old.id,
        name: _name.text.trim(),
        dob: _dob,
        gender: _gender,
        bloodGroup: _blood.text.trim(),
        relationId: _relation,
        profession: _profession.text.trim(),
        nationality: _nationality.text.trim(),
        address: _address.text.trim(),
        contactNo: _contact.text.trim(),
        pf: _pf,
        esic: _esic,
        gratuity: _gratuity,
      ),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();

    return AppDialogShell(
      title: widget.member == null
          ? 'Add Family Details'
          : 'Edit Family Details',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field('Name', _name),
          _labelled(
            'Date of birth',
            InkWell(
              onTap: _pickDob,
              child: InputDecorator(
                decoration: appDialogFieldDecoration(),
                child: Text(
                  _dob.isEmpty ? 'Select date' : _dob,
                  style: _text(13),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _dropdown('Gender', _gender, const {
                  'male': 'Male',
                  'female': 'Female',
                  'other': 'Other',
                }, (v) => setState(() => _gender = v)),
              ),
              SizedBox(width: 5),
              Expanded(
                child: _dropdown('Relation', _relation, {
                  for (final r in provider.relations) r.id: r.name,
                }, (v) => setState(() => _relation = v)),
              ),
            ],
          ),

          Row(
            children: [
              Expanded(child: _field('Blood group', _blood)),
              SizedBox(width: 5),
              Expanded(child: _field('Profession', _profession)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field('Nationality', _nationality)),
              SizedBox(width: 5),
              Expanded(
                child: _field(
                  'Contact',
                  _contact,
                  keyboard: TextInputType.phone,
                ),
              ),
            ],
          ),
          _field('Address', _address),
          _check('PF eligible', _pf, (v) => setState(() => _pf = v)),
          _check('ESIC eligible', _esic, (v) => setState(() => _esic = v)),
          _check(
            'Gratuity eligible',
            _gratuity,
            (v) => setState(() => _gratuity = v),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_error!, style: _text(12, color: AppColors.danger)),
            ),
          AppDialogActions(
            primaryLabel: 'Save',
            busy: provider.isSaving,
            onPrimary: _save,
          ),
        ],
      ),
    );
  }

  Widget _labelled(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _text(12, weight: FontWeight.w700)),
        const SizedBox(height: 6),
        child,
      ],
    ),
  );

  Widget _field(
    String label,
    TextEditingController c, {
    TextInputType? keyboard,
  }) => _labelled(
    label,
    TextField(
      controller: c,
      keyboardType: keyboard,
      style: _text(14),
      decoration: appDialogFieldDecoration(hint: 'Enter $label'),
    ),
  );

  Widget _dropdown(
    String label,
    String value,
    Map<String, String> options,
    ValueChanged<String> onChanged,
  ) => _labelled(
    label,
    DropdownButtonFormField<String>(
      initialValue: options.containsKey(value) ? value : null,
      isExpanded: true,
      hint: Text('Select', style: _text(13, color: AppColors.muted)),
      decoration: appDialogFieldDecoration(),
      items: [
        for (final o in options.entries)
          DropdownMenuItem(value: o.key, child: Text(o.value)),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    ),
  );

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) =>
      CheckboxListTile(
        value: value,
        onChanged: (v) => onChanged(v ?? false),
        title: Text(label, style: _text(13)),
        activeColor: AppColors.appColor,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        dense: true,
      );
}

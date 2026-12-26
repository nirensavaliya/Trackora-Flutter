import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';

import '../Provider/personal_profile_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  // dropdown ke options (backend se confirm kar lo)
  static const _bloodGroups = [
    'a+',
    'a-',
    'b+',
    'b-',
    'ab+',
    'ab-',
    'o+',
    'o-',
  ];
  static const _maritalStatus = ['single', 'married', 'divorced', 'widowed'];
  static const _nationalities = ['indian', 'other'];
  static const _religions = [
    'hinduism',
    'islam',
    'christianity',
    'sikhism',
    'buddhism',
    'jainism',
    'other',
  ];
  static const _castes = ['general', 'obc', 'sc', 'st'];

  final _placeOfBirth = TextEditingController();
  final _fatherName = TextEditingController();
  final _spouseName = TextEditingController();
  final _identityMark = TextEditingController();
  final _marriageDateText = TextEditingController();

  String _marriageDate = ''; // API format yyyy-MM-dd
  String _bloodGroup = '';
  String _marital = '';
  String _nationality = '';
  String _religion = '';
  String _caste = '';
  int _formVersion = 0; // dropdown ko naye data se dobara banane ke liye

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _placeOfBirth.dispose();
    _fatherName.dispose();
    _spouseName.dispose();
    _identityMark.dispose();
    _marriageDateText.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final provider = context.read<PersonalInfoProvider>();
    await provider.load();
    final info = provider.info;
    if (!mounted || info == null) return;

    setState(() {
      _placeOfBirth.text = info.placeOfBirth;
      _fatherName.text = info.fatherName;
      _spouseName.text = info.spouseName;
      _identityMark.text = info.identityMark;
      _setDate(info.marriageDate);
      _bloodGroup = info.bloodGroup;
      _marital = info.maritalStatus;
      _nationality = info.nationality;
      _religion = info.religion;
      _caste = info.caste;
      _formVersion++;
    });
  }

  void _setDate(String value) {
    _marriageDate = value;
    final date = DateTime.tryParse(value);
    _marriageDateText.text = date == null
        ? ''
        : '${date.day.toString().padLeft(2, '0')}/'
              '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final first = DateTime(1950);
    final last = DateTime(DateTime.now().year + 1, 12, 31);
    var initial = DateTime.tryParse(_marriageDate) ?? DateTime.now();
    if (initial.isBefore(first) || initial.isAfter(last)) {
      initial = DateTime.now();
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    _setDate(picked.toIso8601String().substring(0, 10));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final provider = context.read<PersonalInfoProvider>();
    final current = provider.info;
    if (current == null) return;

    final error = await provider.save(
      current.copyWith(
        placeOfBirth: _placeOfBirth.text.trim(),
        bloodGroup: _bloodGroup,
        maritalStatus: _marital,
        marriageDate: _marriageDate,
        nationality: _nationality,
        religion: _religion,
        caste: _caste,
        fatherName: _fatherName.text.trim(),
        spouseName: _spouseName.text.trim(),
        identityMark: _identityMark.text.trim(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Personal information updated'),
        backgroundColor: error == null ? AppColors.appColor : Colors.redAccent,
      ),
    );
  }

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.title,
  }) => TextStyle(
    fontFamily: FontFamily.interFor(weight),
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  InputDecoration _decoration(String hint, IconData icon, {Widget? suffix}) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: _text(13, color: AppColors.muted),
      prefixIcon: Icon(icon, size: 20, color: AppColors.appColor),
      suffixIcon: suffix,
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF5F9F8),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.appColor, 1.5),
    );
  }

  Widget _labeled(String label, Widget field) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _text(12, weight: FontWeight.w800)),
        const SizedBox(height: 6),
        field,
      ],
    ),
  );

  Widget _input(
    String label,
    TextEditingController controller,
    IconData icon,
  ) => _labeled(
    label,
    TextField(
      controller: controller,
      style: _text(13),
      textInputAction: TextInputAction.next,
      decoration: _decoration('Enter ${label.toLowerCase()}', icon),
    ),
  );

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    IconData icon,
    ValueChanged<String> onChanged,
  ) {
    // server ki value list me na ho to bhi dikhe
    final items = [
      ...options,
      if (value.isNotEmpty && !options.contains(value)) value,
    ];
    return _labeled(
      label,
      DropdownButtonFormField<String>(
        key: ValueKey('$label-$_formVersion'),
        initialValue: value.isEmpty ? null : value,
        isExpanded: true,
        style: _text(13),
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        hint: Text('Select', style: _text(13, color: AppColors.muted)),
        decoration: _decoration('', icon),
        items: [
          for (final item in items)
            DropdownMenuItem(
              value: item,
              child: Text(
                item.length <= 3
                    ? item.toUpperCase()
                    : '${item[0].toUpperCase()}${item.substring(1)}',
              ),
            ),
        ],
        onChanged: (v) => onChanged(v ?? ''),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 2),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: _text(14, weight: FontWeight.w800, color: AppColors.appColor),
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PersonalInfoProvider>();
    final ready = provider.info != null;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Personal',
        showAction: false,
        onTap: null,
      ),
      // data load hone se pehle save nahi
      bottomNavigationBar: !ready
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: ElevatedButton(
                  onPressed: provider.isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: provider.isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Save',
                          style: _text(
                            15,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (provider.errorMessage != null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    provider.errorMessage!,
                    style: _text(13, color: AppColors.muted),
                  ),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          else if (ready)
            ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                _section('Basic details', [
                  _input(
                    'Place of birth',
                    _placeOfBirth,
                    Icons.location_on_outlined,
                  ),
                  _dropdown(
                    'Blood group',
                    _bloodGroup,
                    _bloodGroups,
                    Icons.bloodtype_outlined,
                    (v) => _bloodGroup = v,
                  ),
                  _input(
                    'Identity mark',
                    _identityMark,
                    Icons.fingerprint_rounded,
                  ),
                ]),
                _section('Family & marital', [
                  _input(
                    'Father name',
                    _fatherName,
                    Icons.person_outline_rounded,
                  ),
                  _dropdown(
                    'Marital status',
                    _marital,
                    _maritalStatus,
                    Icons.favorite_border_rounded,
                    (v) => _marital = v,
                  ),
                  _input(
                    'Spouse name',
                    _spouseName,
                    Icons.people_outline_rounded,
                  ),
                  _labeled(
                    'Marriage date',
                    TextField(
                      controller: _marriageDateText,
                      readOnly: true,
                      onTap: _pickDate,
                      style: _text(13),
                      decoration: _decoration(
                        'Select date',
                        Icons.calendar_today_outlined,
                      ),
                    ),
                  ),
                ]),
                _section('Other details', [
                  _dropdown(
                    'Nationality',
                    _nationality,
                    _nationalities,
                    Icons.flag_outlined,
                    (v) => _nationality = v,
                  ),
                  _dropdown(
                    'Religion',
                    _religion,
                    _religions,
                    Icons.temple_hindu_outlined,
                    (v) => _religion = v,
                  ),
                  _dropdown(
                    'Caste',
                    _caste,
                    _castes,
                    Icons.groups_outlined,
                    (v) => _caste = v,
                  ),
                ]),
              ],
            ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }
}

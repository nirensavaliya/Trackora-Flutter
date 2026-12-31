import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';

import '../../core/constants/App_Font.dart';
import '../../core/widgets/common_textfild.dart';
import 'Provider/employee_lookup_provider.dart';
import 'Provider/employee_provider.dart';

class EmployeeDocumentEntry {
  String documentType;
  final TextEditingController documentNoController;
  final TextEditingController nameController;

  EmployeeDocumentEntry({this.documentType = 'aadhaar_card'})
      : documentNoController = TextEditingController(),
        nameController = TextEditingController();

  void dispose() {
    documentNoController.dispose();
    nameController.dispose();
  }
}

class AddEmployeeScreen extends StatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController passwordController = TextEditingController();
  final List<EmployeeDocumentEntry> documents = [];
  final Map<String, TextEditingController> _controllers = {};

  TextEditingController _ctrl(String label, [String initial = '']) =>
      _controllers.putIfAbsent(
        label,
            () => TextEditingController(text: initial),
      );

  bool sendInvitation = true;
  bool autoEmployeeCode = true;
  bool _saving = false;
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;

  String? title;
  String? gender;
  String? businessUnit;
  String? location = 'Head Office';
  String? department;
  String? subDepartment;
  String? designation;
  String? grade;
  String? workerType = 'Permanent';
  String? skillType;
  String? reportingManager = 'No reporting manager';
  String? shift;
  String? weeklyOff;
  String? attendancePolicy;
  String? overtimeRule;
  String? leavePlan;
  String? holidayGroup;
  String? employmentType = 'Permanent';
  String? assignedRole = 'Employee';
  String? paymentType = 'Bank transfer';

  DateTime? dob;
  DateTime? joiningDate = DateTime.now();
  DateTime? confirmationDate;

  final List<String> titles = [
    'Mr.',
    'Mrs.',
    'Ms.',
    'Miss',
    'Mx.',
    'Dr.',
    'Prof.',
  ];

  final List<String> genders = ['Male', 'Female', 'Other'];

  final List<String> paymentTypes = ['Bank transfer', 'Cash', 'Cheque'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EmployeeLookupProvider>().loadAll();
      _loadNextCode();
    });
  }

  Future<void> _loadNextCode() async {
    final code = await context.read<EmployeeLookupProvider>().fetchNextCode();
    if (!mounted || !autoEmployeeCode) return;
    if (code == null) {
      _show('Could not load employee code');
      return;
    }
    _setControllerText('Employee code', code);
  }

  void _show(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  String? _date(DateTime? d) => d?.toIso8601String().split('T').first;

  Future<void> _save({bool draft = false}) async {
    final employees = context.read<EmployeeProvider>();
    final lookups = context.read<EmployeeLookupProvider>();

    if (_saving || employees.isLoading) return;

    if (!_formKey.currentState!.validate()) {
      // After the first failed save, errors update while the user types.
      setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
      _show('Please correct the highlighted fields');
      return;
    }
    if (dob == null || joiningDate == null) {
      _show('Please select date of birth and date of joining');
      return;
    }

    _saving = true;
    try {
      String text(String label) => _ctrl(label).text.trim();

      final code = autoEmployeeCode
          ? await lookups.fetchNextCode()
          : text('Employee code');
      if (!mounted) return;

      if (code == null || code.isEmpty) {
        _show('Could not get employee code. Please try again');
        return;
      }
      if (autoEmployeeCode) _setControllerText('Employee code', code);

      final body = <String, dynamic>{
        'name': text('Display name'),
        'firstName': text('First name'),
        'middleName': text('Middle name'),
        'lastName': text('Last name (surname)'),
        'nickName': text('Nick name'),
        'title': title?.replaceAll('.', ''),
        'gender': gender?.toUpperCase(),
        'email': text('Email'),
        'mobile': text('Mobile number'),
        'password': sendInvitation ? null : passwordController.text,
        'role': const {'HR': 'HR', 'Admin': 'ADMIN'}[assignedRole] ?? 'USER',
        'employeeCode': code,
        'punchCode': text('Punch code'),
        'dateOfBirth': _date(dob),
        'joinDate': _date(joiningDate),
        'confirmationDate': _date(confirmationDate),
        'probationDays': int.tryParse(text('Probation period (days)')),
        'noticePeriodDays': int.tryParse(text('Notice period (days)')),
        'paymentType': const {
          'Bank transfer': 'BANK',
          'Cash': 'CASH',
          'Cheque': 'CHEQUE',
        }[paymentType],
        if (draft) 'status': 'DRAFT',
        ...lookups.toBody(),
      }..removeWhere((key, value) => value == null || value == '');

      final ok = await employees.saveEmployee(body);
      _saving = false; // 👈 here

      if (!mounted) return;

      _show(ok ? 'Employee saved' : employees.errorMessage ?? 'Failed to save');
      if (ok) Navigator.pop(context, true);
    } finally {
      _saving = false;
    }
  }

  void _setControllerText(String label, String value) {
    final controller = _ctrl(label);

    if (controller.text == value) return;

    controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  // First, Middle, Last name → Display name
  void _updateDisplayName() {
    final firstName = _ctrl('First name').text.trim();
    final middleName = _ctrl('Middle name').text.trim();
    final lastName = _ctrl('Last name (surname)').text.trim();

    final displayName = [
      firstName,
      middleName,
      lastName,
    ].where((name) => name.isNotEmpty).join(' ');

    _setControllerText('Display name', displayName);
  }

  // Display name → First, Middle, Last name
  void _updateNameFields(String value) {
    final parts = value.trim().isEmpty
        ? <String>[]
        : value.trim().split(RegExp(r'\s+'));

    final firstName = parts.isNotEmpty ? parts.first : '';
    final lastName = parts.length > 1 ? parts.last : '';
    final middleName = parts.length > 2
        ? parts.sublist(1, parts.length - 1).join(' ')
        : '';

    _setControllerText('First name', firstName);
    _setControllerText('Middle name', middleName);
    _setControllerText('Last name (surname)', lastName);
  }

  void _updateAgeFromDob(DateTime date) {
    final today = DateTime.now();

    int age = today.year - date.year;

    if (today.month < date.month ||
        (today.month == date.month && today.day < date.day)) {
      age--;
    }

    _setControllerText('Age', age >= 0 ? age.toString() : '');
  }

  @override
  void dispose() {
    passwordController.dispose();

    for (final document in documents) {
      document.dispose();
    }
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _apiDropdown(String label, Lookup type, {bool required = false}) {
    final p = context.watch<EmployeeLookupProvider>();
    final items = p.options(type);
    final value = items.any((o) => o.id == p.selected[type])
        ? p.selected[type]
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, required),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            key: ValueKey('${type.name}-$value-${items.length}'),
            initialValue: value,
            isExpanded: true,
            decoration: _decoration(
              p.isLoading
                  ? 'Loading...'
                  : p.failed.contains(type)
                  ? 'Could not load'
                  : 'Select ${label.toLowerCase()}',
            ),
            items: [
              if (!required)
                const DropdownMenuItem(value: null, child: Text('Select')),
              for (final o in items)
                DropdownMenuItem(
                  value: o.id,
                  child: Text(o.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => p.select(type, v),
            validator: required
                ? (v) => v == null ? 'Please select $label' : null
                : null,
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF253B38),
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _passwordField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Password', true),
          const SizedBox(height: 7),
          CommonTextField(
            controller: passwordController,
            hintText: 'Enter password',
            obscureText: true,
            fontSize: 14,
            borderRadius: 9,
            validator: (value) {
              // Password required only when invitation is disabled.
              if (!sendInvitation) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter password';
                }

                if (value.length < 8) {
                  return 'Password must be at least 8 characters';
                }
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _field(
      String label, {
        String? hint,
        String? initialValue,
        TextInputType keyboardType = TextInputType.text,
        bool required = false,
        int maxLines = 1,
        List<TextInputFormatter>? inputFormatters,
        bool readOnly = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, required),
          const SizedBox(height: 7),
          CommonTextField(
            controller: _ctrl(label, initialValue ?? ''),
            hintText: hint ?? 'Enter $label',
            textInputType: keyboardType,
            maxLine: maxLines,
            inputFormatters: inputFormatters,
            fontSize: 14,
            readOnly: readOnly,

            borderRadius: 9,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (value) {
              switch (label) {
                case 'First name':
                case 'Middle name':
                case 'Last name (surname)':
                  _updateDisplayName();
                  setState(() {});
                  break;

                case 'Display name':
                  _updateNameFields(value);
                  setState(() {});
                  break;
              }
            },
            validator: (value) {
              final text = value?.trim() ?? '';

              if (required && text.isEmpty) {
                return 'Please enter $label';
              }

              if (label == 'Mobile number' && text.isNotEmpty) {
                if (text.length != 10) {
                  return 'Mobile number must be 10 digits';
                }
                if (!RegExp(r'^[6-9]\d{9}$').hasMatch(text)) {
                  return 'Enter a valid mobile number';
                }
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _label(String label, bool required) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsMedium,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF42534F),
        ),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: const Color(0xFF8F8F8F),
        fontSize: 14,
        fontFamily: FontFamily.poppinsRegular,
        fontWeight: FontWeight.w400,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      filled: true,
      fillColor: const Color(0xFFFCFEFE),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFDCE5E4), width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFDCE5E4), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: AppColors.appColor, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: AppColors.appColor, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: AppColors.appColor, width: 1.2),
      ),
    );
  }

  Widget _dropdown(
      String label,
      String? value,
      List<String> items,
      ValueChanged<String?> onChanged, {
        bool required = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, required),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            initialValue: items.contains(value) ? value : null,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: Color(0xFF71827E),
            ),
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textDark,
              fontFamily: FontFamily.poppinsRegular,
              fontWeight: FontWeight.w400,
            ),
            decoration: _decoration('Select ${label.toLowerCase()}'),
            items: items.map((item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(
                  item,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textDark,
                    fontFamily: FontFamily.poppinsRegular,
                  ),
                ),
              );
            }).toList(),
            onChanged: onChanged,
            validator: required
                ? (value) {
              if (value == null) {
                return 'Please select $label';
              }
              return null;
            }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _dateField(
      String label,
      DateTime? date,
      ValueChanged<DateTime> onSelected, {
        bool required = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, required),
          const SizedBox(height: 7),
          InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () async {
              final selected = await showDatePicker(
                context: context,
                initialDate: date ?? DateTime.now(),
                firstDate: DateTime(1950),
                lastDate: DateTime(2100),
              );

              if (selected != null) {
                onSelected(selected);
              }
            },
            child: InputDecorator(
              decoration: _decoration('dd/mm/yyyy'),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      date == null
                          ? 'dd/mm/yyyy'
                          : '${date.day.toString().padLeft(2, '0')}/'
                          '${date.month.toString().padLeft(2, '0')}/'
                          '${date.year}',
                      style: TextStyle(
                        fontSize: 13,
                        color: date == null
                            ? const Color(0xFF9AA6A3)
                            : const Color(0xFF263B38),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: Color(0xFF71827E),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Fixed checkbox layout: no Expanded inside this Row.
  Widget _checkboxTile() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(
          value: sendInvitation,
          activeColor: AppColors.appColor,
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: (value) {
            setState(() {
              sendInvitation = value ?? false;
            });
          },
        ),
        const Text('Send invitation email', style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _employeeCodeType() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Employee code type', false),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            children: [
              ChoiceChip(
                label: const Text('Auto'),
                selected: autoEmployeeCode,
                onSelected: (_) {
                  setState(() {
                    autoEmployeeCode = true;
                  });
                },
                selectedColor: AppColors.appColor.withValues(alpha: 0.13),
                labelStyle: TextStyle(fontSize: 12, color: AppColors.appColor),
              ),
              ChoiceChip(
                label: const Text('Manual'),
                selected: !autoEmployeeCode,
                onSelected: (_) {
                  setState(() {
                    autoEmployeeCode = false;
                  });
                },
                selectedColor: AppColors.appColor.withValues(alpha: 0.13),
                labelStyle: TextStyle(fontSize: 12, color: AppColors.appColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _photoSection() {
    final firstName = _ctrl('First name').text.trim();
    final lastName = _ctrl('Last name (surname)').text.trim();

    String initials = '';

    if (firstName.isNotEmpty) {
      initials += firstName[0].toUpperCase();
    }

    if (lastName.isNotEmpty) {
      initials += lastName[0].toUpperCase();
    }

    if (initials.isEmpty) {
      initials = 'E';
    }

    return Center(
      child: Column(
        children: [
          Container(
            height: 82,
            width: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEAF3F1),
              border: Border.all(color: const Color(0xFFD9E8E4)),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.appColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.add_a_photo_outlined, size: 16),
            label: const Text('Add photo'),
            style: TextButton.styleFrom(foregroundColor: AppColors.appColor),
          ),
        ],
      ),
    );
  }

  Widget _documentSection() {
    const Map<String, String> documentTypes = {
      'aadhaar_card': 'Aadhaar Card',
      'pan_card': 'PAN Card',
      'passport': 'Passport',
      'voterid_card': 'Voter ID Card',
      'driving_license': 'Driving License',
      'previous_experience': 'Previous Experience',
      'degrees_certificates': 'Degrees & Certificates',
      'address_proof': 'Address Proof',
      'signature': 'Signature',
      'birth_certificate': 'Birth Certificate',
    };

    Widget documentTypeField(EmployeeDocumentEntry document) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Document Type', false),
          const SizedBox(height: 7),
          DropdownButtonFormField<String>(
            initialValue: document.documentType,
            isExpanded: true,
            decoration: _decoration('Select document type'),
            items: documentTypes.entries.map((entry) {
              return DropdownMenuItem<String>(
                value: entry.key,
                child: Text(
                  entry.value,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textDark,
                    fontFamily: FontFamily.poppinsRegular,
                  ),
                ),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  document.documentType = value;
                });
              }
            },
          ),
        ],
      );
    }

    Widget documentNumberField(EmployeeDocumentEntry document) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Document No', false),
          const SizedBox(height: 7),
          CommonTextField(
            controller: document.documentNoController,
            hintText: 'Enter document number',
            fontSize: 13,
            borderRadius: 9,
            textCapitalization: TextCapitalization.characters,
          ),
        ],
      );
    }

    Widget documentNameField(EmployeeDocumentEntry document) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Name As Per Document', false),
          const SizedBox(height: 7),
          CommonTextField(
            controller: document.nameController,
            hintText: 'Enter name as per document',
            fontSize: 13,
            borderRadius: 9,
            textCapitalization: TextCapitalization.words,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Employee Documents',
          trailing: ElevatedButton.icon(
            onPressed: () {
              setState(() {
                documents.add(EmployeeDocumentEntry());
              });
            },
            icon: const Icon(Icons.add, size: 17),
            label: const Text('Add Document'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              textStyle: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        if (documents.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            decoration: BoxDecoration(
              color: const Color(0xFFFCFEFE),
              border: Border.all(color: const Color(0xFFDCE5E4)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.folder_open_outlined,
                  size: 30,
                  color: AppColors.appColor,
                ),
                const SizedBox(height: 8),
                Text(
                  'No documents added',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsMedium,
                    fontSize: 12,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Click Add Document to add employee document details.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 11,
                    color: Color(0xFF82918D),
                  ),
                ),
              ],
            ),
          )
        else
          ...documents.asMap().entries.map((entry) {
            final index = entry.key;
            final document = entry.value;

            return Container(
              key: ObjectKey(document),
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFCFEFE),
                border: Border.all(color: const Color(0xFFDCE5E4)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 650;

                  if (isWide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: documentTypeField(document)),
                            const SizedBox(width: 14),
                            Expanded(child: documentNumberField(document)),
                            const SizedBox(width: 14),
                            Expanded(child: documentNameField(document)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () {
                            setState(() {
                              documents.removeAt(index);
                              document.dispose();
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF286C60),
                            side: const BorderSide(color: Color(0xFFDCE5E4)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: FontFamily.poppinsMedium,
                              fontSize: 12,
                            ),
                          ),
                          child: const Text('Remove'),
                        ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      documentTypeField(document),
                      const SizedBox(height: 12),
                      documentNumberField(document),
                      const SizedBox(height: 12),
                      documentNameField(document),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              documents.removeAt(index);
                              document.dispose();
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF286C60),
                            side: const BorderSide(color: Color(0xFFDCE5E4)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: FontFamily.poppinsMedium,
                              fontSize: 12,
                            ),
                          ),
                          child: const Text('Remove'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          }),
      ],
    );
  }

  Widget _bottomButtons() {
    return Row(
      spacing: 5,
      children: [
        Expanded(
          flex: 4,
          child: OutlinedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.appColor,
              side: BorderSide(color: AppColors.appColor),
              minimumSize: const Size(0, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: const Text('Cancel'),
          ),
        ),
        Expanded(
          flex: 5,
          child: OutlinedButton(
            onPressed: () => _save(draft: true), // Save as Draft
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.appColor,
              side: BorderSide(color: AppColors.appColor),
              minimumSize: const Size(0, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: const Text('Save as Draft'),
          ),
        ),
        Expanded(
          flex: 3,
          child: ElevatedButton(
            onPressed: () => _save(), // Save
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: const Text(
              'Save',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      appBar: WorkforceAppBar(
        title: 'Add Employee',
        showAction: false,
        onTap: () {},
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: _autoValidate,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _photoSection(),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Basic details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF253B38),
                      ),
                    ),
                  ),
                  _checkboxTile(),
                ],
              ),

              _dropdown(
                'Title',
                title,
                titles,
                    (v) => setState(() => title = v),
              ),

              _field('First name', required: true),

              _field('Middle name'),

              _field('Last name (surname)', required: true),

              _field('Display name', required: true),

              _field('Nick name'),

              _dropdown(
                'Gender',
                gender,
                genders,
                    (v) => setState(() => gender = v),
                required: true,
              ),

              _dateField('Date of birth', dob, (v) {
                setState(() {
                  dob = v;
                });
                _updateAgeFromDob(v);
              }, required: true),

              _field(
                'Age',
                hint: 'Automatically calculated',
                keyboardType: TextInputType.number,
                readOnly: true,
              ),

              _dateField(
                'Date of joining',
                joiningDate,
                    (v) => setState(() => joiningDate = v),
                required: true,
              ),

              _field(
                'Probation period (days)',
                initialValue: '0',
                keyboardType: TextInputType.number,
                required: true,
              ),

              _field(
                'Notice period (days)',
                initialValue: '30',
                keyboardType: TextInputType.number,
                required: true,
              ),

              _dateField(
                'Confirmation date',
                confirmationDate,
                    (v) => setState(() => confirmationDate = v),
              ),

              _field(
                'Email',
                hint: 'name@company.com',
                keyboardType: TextInputType.emailAddress,
                required: true,
              ),

              _field(
                'Mobile number',
                hint: '10-digit mobile',
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
              ),

              if (!sendInvitation) _passwordField(),

              _sectionTitle('Employee work & post'),

              _apiDropdown('Business unit', Lookup.businessUnit),

              _apiDropdown('Location', Lookup.branch, required: true),

              _employeeCodeType(),

              _field(
                'Employee code',
                hint: autoEmployeeCode
                    ? 'Auto generated'
                    : 'Enter employee code',
                readOnly: autoEmployeeCode,
                required: !autoEmployeeCode,
              ),

              _field('Punch code', hint: 'e.g. 1042'),

              _apiDropdown('Department', Lookup.department, required: true),

              _apiDropdown('Sub department', Lookup.subDepartment),

              _apiDropdown('Designation', Lookup.designation, required: true),

              _apiDropdown('Grade', Lookup.grade),

              _apiDropdown('Worker type', Lookup.workerType, required: true),

              _apiDropdown('Skill type', Lookup.skillType),

              _apiDropdown('Reporting manager', Lookup.reportingManager),

              _apiDropdown('Shift', Lookup.shift),

              _apiDropdown('Weekly off', Lookup.weeklyOff),

              _apiDropdown('Shift & weekly off rule', Lookup.shiftRule),


              _apiDropdown('Time Tracking', Lookup.attendancePolicy),

              _apiDropdown('Attendance penalty rule', Lookup.attendancePenaltyRule),

              _apiDropdown('Overtime rule', Lookup.overtimeRule),

              _apiDropdown('Leave plan', Lookup.leavePlan),

              _apiDropdown('Holiday', Lookup.holidayGroup),

              _dropdown('Assigned role', assignedRole, [
                'Employee',
                'HR',
                'Admin',
              ], (v) => setState(() => assignedRole = v)),

              _sectionTitle('Employee bank details'),

              _dropdown(
                'Payment type',
                paymentType,
                paymentTypes,
                    (v) => setState(() => paymentType = v),
                required: true,
              ),

              _documentSection(),

              const SizedBox(height: 20),

              _bottomButtons(),
            ],
          ),
        ),
      ),
    );
  }
}
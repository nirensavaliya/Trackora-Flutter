import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/common_textfild.dart';
import 'package:trackora/screens/Setting/Provider/Setting_Provider.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import 'package:trackora/core/constants/App_Font.dart';

class MyProfileView extends StatefulWidget {
  const MyProfileView({super.key});

  @override
  State<MyProfileView> createState() => _MyProfileViewState();
}

class _MyProfileViewState extends State<MyProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SettingProvider>().getProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SettingProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'My Profile',
        showAction: false,
        onTap: () {},
      ),
      body: p.isProfileLoading
          ? const AppLoaderOverlay()
          : p.profile == null
          ? Center(
              child: TextButton(
                onPressed: p.getProfile,
                child: const Text('Could not load profile. Tap to retry'),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(p),
                  const SizedBox(height: 20),
                  _row(
                    _field('Title', p.titleController),
                    _field('First name', p.firstNameController),
                  ),
                  _row(
                    _field('Middle name', p.middleNameController),
                    _field('Last name', p.lastNameController),
                  ),
                  _row(
                    _field('Nick name', p.nickNameController),
                    _field('Full name', p.fullNameController),
                  ),
                  _row(_date(p, 'Date of birth', p.dobController), _gender(p)),
                  _field(
                    'Email',
                    p.emailController,
                    type: TextInputType.emailAddress,
                  ),
                  _row(
                    _field(
                      'Mobile',
                      p.mobileController,
                      type: TextInputType.phone,
                    ),
                    _field(
                      'Alternate mobile',
                      p.alternateMobileController,
                      type: TextInputType.phone,
                    ),
                  ),
                  _row(
                    _field('Punch code', p.punchCodeController),
                    _field(
                      'Notice period (days)',
                      p.noticePeriodController,
                      type: TextInputType.number,
                    ),
                  ),
                  _row(
                    _date(p, 'Confirmation date', p.confirmationDateController),
                    _field('Designation', p.designationController),
                  ),
                  _field('Reporting manager', p.reportingManagerController),
                  _field('Work type', p.workTypeController),
                  const SizedBox(height: 10),
                  _saveButton(p),
                ],
              ),
            ),
    );
  }

  Widget _header(SettingProvider p) {
    final data = p.profile!;
    final name = data.genEmployeeFullName ?? '';
    final avatar = p.removeAvatar ? null : data.avatar;

    final initial = Center(
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.appColor,
        ),
      ),
    );

    final details = [
      data.employeeCode,
      data.designationName,
      data.departmentName,
    ].where((v) => v != null && v.isNotEmpty).join(' · ');

    Widget photo = initial;

    if (p.newAvatarPath != null) {
      photo = Image.file(File(p.newAvatarPath!), fit: BoxFit.cover);
    } else if (avatar != null) {
      photo = Image.network(
        avatar,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => initial,
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.appColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Profile Photo
          Container(
            width: 62,
            height: 62,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: photo,
          ),

          const SizedBox(width: 10),

          // Employee Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  details.isEmpty ? 'Employee Profile' : details,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // Upload & Remove Buttons - Right Column
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              InkWell(
                onTap: p.isProfileSaving ? null : p.pickAvatar,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.appColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    'Upload photos',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              if (p.newAvatarPath != null || avatar != null) ...[
                const SizedBox(height: 7),

                InkWell(
                  onTap: p.isProfileSaving ? null : p.markAvatarRemoved,
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Text(
                      'Remove',
                      style: TextStyle(
                        color: Colors.red.shade600,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(Widget left, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 10),
      Expanded(child: right),
    ],
  );

  InputDecoration _decoration({String? hint, Widget? icon}) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      hintText: hint,
      suffixIcon: icon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      enabledBorder: border(Colors.grey.shade300),
      focusedBorder: border(AppColors.appColor),
    );
  }

  Widget _labelled(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            color: AppColors.textGrey,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
  }) => _labelled(
    label,
    CommonTextField(
      controller: controller,
      hintText: '',
      fontSize: 15,
      borderRadius: 13,
      textInputType: type,
      textInputAction: TextInputAction.next,
    ),
  );

  Widget _date(
    SettingProvider p,
    String label,
    TextEditingController controller,
  ) {
    final date = DateTime.tryParse(controller.text);
    final text = date == null
        ? 'dd/mm/yyyy'
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

    return _labelled(
      label,
      InkWell(
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: date ?? DateTime.now(),
            firstDate: DateTime(1940),
            lastDate: DateTime(2100),
          );
          if (picked != null && mounted) p.setDate(controller, picked);
        },
        child: InputDecorator(
          decoration: _decoration(
            icon: const Icon(Icons.calendar_today, size: 16),
          ),
          child: Text(text, style: const TextStyle(fontSize: 14)),
        ),
      ),
    );
  }

  Widget _gender(SettingProvider p) {
    // Keep an unexpected server value in the list so the dropdown never crashes.
    final options = {
      'male',
      'female',
      'other',
      if (p.gender != null) p.gender!,
    };
    return _labelled(
      'Gender',
      DropdownButtonFormField<String>(
        initialValue: p.gender,
        isExpanded: true,
        decoration: _decoration(hint: 'Select'),
        items: [
          for (final g in options) DropdownMenuItem(value: g, child: Text(g)),
        ],
        onChanged: p.setGender,
      ),
    );
  }

  Widget _saveButton(SettingProvider p) => SizedBox(
    height: 50,
    child: ElevatedButton(
      onPressed: p.isProfileSaving
          ? null
          : () async {
              final success = await p.updateProfile();
              Fluttertoast.showToast(
                msg: success
                    ? 'Updated successfully'
                    : p.errorMessage ?? 'Failed to update profile',
                backgroundColor: success ? AppColors.appColor : Colors.red,
                textColor: Colors.white,
              );
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(p.isProfileSaving ? 'Saving…' : 'Save'),
    ),
  );
}

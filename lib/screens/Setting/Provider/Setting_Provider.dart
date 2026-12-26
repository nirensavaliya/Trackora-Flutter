import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/basic_details_model.dart';
import 'package:trackora/data/models/SettingMe_model.dart';

import '../../../core/utills/camera_permission.dart';

class SettingProvider extends ChangeNotifier {
  String? errorMessage;
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';
  Map<String, String> get _headers => {'Authorization': 'Bearer $token'};

  bool isProfileLoading = false;
  bool isProfileSaving = false;
  BasicDetailsModel? profile;

  final titleController = TextEditingController();
  final firstNameController = TextEditingController();
  final middleNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final nickNameController = TextEditingController();
  final fullNameController = TextEditingController();
  final dobController = TextEditingController();
  final emailController = TextEditingController();
  final mobileController = TextEditingController();
  final alternateMobileController = TextEditingController();
  final punchCodeController = TextEditingController();
  final noticePeriodController = TextEditingController();
  final confirmationDateController = TextEditingController();
  final designationController = TextEditingController();
  final reportingManagerController = TextEditingController();
  final workTypeController = TextEditingController();
  String? gender;
  String? newAvatarPath;
  bool removeAvatar = false;

  Future<void> pickAvatar() async {
    final permission = await requestCameraPermission();

    if (permission == CameraPermissionResult.permanentlyDenied) {
      errorMessage =
          'Camera permission permanently denied. Please enable it from settings.';
      notifyListeners();
      await openAppSettings();
      return;
    }

    if (permission == CameraPermissionResult.denied) {
      errorMessage = 'Camera permission denied';
      notifyListeners();
      return;
    }

    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );

    if (image == null) return;

    newAvatarPath = image.path;
    removeAvatar = false;
    notifyListeners();
  }

  void markAvatarRemoved() {
    newAvatarPath = null;
    removeAvatar = profile?.avatar != null;
    notifyListeners();
  }

  /// Uploads the file and returns its URL.
  Future<String> _uploadImage(String path) async {
    final isPng = path.toLowerCase().endsWith('.png');
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        path,
        filename: path.split('/').last,
        contentType: DioMediaType('image', isPng ? 'png' : 'jpeg'),
      ),
    });
    final response = await ApiService().postRequest(
      ApiConstants.upload,
      data: formData,
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Image upload failed');
    }
    return response.data['data']['files'][0] as String;
  }

  List<TextEditingController> get _profileFields => [
    titleController,
    firstNameController,
    middleNameController,
    lastNameController,
    nickNameController,
    fullNameController,
    dobController,
    emailController,
    mobileController,
    alternateMobileController,
    punchCodeController,
    noticePeriodController,
    confirmationDateController,
    designationController,
    reportingManagerController,
    workTypeController,
  ];

  Future<void> getProfile() async {
    isProfileLoading = true;
    errorMessage = null;
    profile = null;
    gender = null;
    newAvatarPath = null;
    removeAvatar = false;
    for (final c in _profileFields) {
      c.clear();
    }
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.myProfile,
        headers: _headers,
      );

      if (response.statusCode == 200) {
        profile = BasicDetailsModel.fromJson(
          Map<String, dynamic>.from(response.data['data']),
        );
        titleController.text = profile!.title ?? '';
        firstNameController.text = profile!.firstName ?? '';
        middleNameController.text = profile!.middleName ?? '';
        lastNameController.text = profile!.lastName ?? '';
        nickNameController.text = profile!.nickName ?? '';
        fullNameController.text = profile!.genEmployeeFullName ?? '';
        dobController.text = profile!.dateOfBirth ?? '';
        emailController.text = profile!.email ?? '';
        mobileController.text = profile!.mobileNo ?? '';
        alternateMobileController.text = profile!.alternateMobileNo ?? '';
        punchCodeController.text = profile!.punchCode ?? '';
        noticePeriodController.text =
            profile!.noticePeriodDays?.toString() ?? '';
        confirmationDateController.text = profile!.confirmationDate ?? '';
        designationController.text = profile!.designationName ?? '';
        reportingManagerController.text = profile!.reportingManagerName ?? '';
        workTypeController.text = profile!.workTypeName ?? '';
        gender = profile!.gender;
      } else {
        errorMessage = 'Failed to load profile';
      }
    } catch (e) {
      debugPrint('PROFILE ERROR = $e');
      errorMessage = 'Failed to load profile';
    } finally {
      isProfileLoading = false;
      notifyListeners();
    }
  }

  void setGender(String? value) {
    gender = value;
    notifyListeners();
  }

  void setDate(TextEditingController controller, DateTime date) {
    controller.text = date.toIso8601String().split('T').first;
    notifyListeners();
  }

  Future<bool> updateProfile() async {
    if (profile == null) return false;
    errorMessage = null;

    // Send only what the person changed.
    final body = <String, dynamic>{};
    void addIfChanged(
      String apiName,
      TextEditingController controller,
      String? oldValue, {
      bool keepEmpty = false,
    }) {
      final text = controller.text.trim();
      if (text == (oldValue ?? '').trim()) return;
      body[apiName] = text.isEmpty && !keepEmpty ? null : text;
    }

    addIfChanged('title', titleController, profile!.title);
    addIfChanged('first_name', firstNameController, profile!.firstName);
    addIfChanged(
      'middle_name',
      middleNameController,
      profile!.middleName,
      keepEmpty: true,
    );
    addIfChanged('last_name', lastNameController, profile!.lastName);
    addIfChanged('nick_name', nickNameController, profile!.nickName);
    addIfChanged(
      'gen_employee_full_name',
      fullNameController,
      profile!.genEmployeeFullName,
    );
    addIfChanged('date_of_birth', dobController, profile!.dateOfBirth);
    addIfChanged('email', emailController, profile!.email);
    addIfChanged('mobile_no', mobileController, profile!.mobileNo);
    addIfChanged(
      'alternate_mobile_no',
      alternateMobileController,
      profile!.alternateMobileNo,
    );
    addIfChanged('punch_code', punchCodeController, profile!.punchCode);
    addIfChanged(
      'confirmation_date',
      confirmationDateController,
      profile!.confirmationDate,
    );
    addIfChanged(
      'designation_name',
      designationController,
      profile!.designationName,
    );
    addIfChanged(
      'reporting_manager_name',
      reportingManagerController,
      profile!.reportingManagerName,
    );
    addIfChanged('work_type_name', workTypeController, profile!.workTypeName);

    final noticeDays = int.tryParse(noticePeriodController.text.trim());
    if (noticeDays != profile!.noticePeriodDays) {
      body['notice_period_days'] = noticeDays;
    }
    if (gender != profile!.gender) body['gender'] = gender;

    if (body.isEmpty && newAvatarPath == null && !removeAvatar) return true;

    isProfileSaving = true;
    notifyListeners();

    try {
      if (removeAvatar) {
        body['avatar'] = null;
      } else if (newAvatarPath != null) {
        body['avatar'] = await _uploadImage(newAvatarPath!);
      }
      debugPrint('PROFILE PATCH BODY = $body');
      final response = await ApiService().patchRequest(
        ApiConstants.myProfile,
        data: body,
        headers: _headers,
      );
      debugPrint('PROFILE PATCH RESPONSE = ${response.data}');

      final code = response.statusCode ?? 0;
      if (code >= 200 && code < 300) {
        await getProfile();
        return true;
      }
      errorMessage = response.data?['message'] ?? 'Failed to update profile';
      return false;
    } catch (e) {
      debugPrint('UPDATE PROFILE ERROR = $e');
      errorMessage = 'Failed to update profile';
      return false;
    } finally {
      isProfileSaving = false;
      notifyListeners();
    }
  }

  // ───────────── Company ─────────────

  bool isLoading = false;
  CompanyResponse? companyResponse;
  final companyNameController = TextEditingController();
  final clientCodeController = TextEditingController();
  final officeLatitudeController = TextEditingController();
  final officeLongitudeController = TextEditingController();
  final geoFenceController = TextEditingController();
  final lateAfterController = TextEditingController();

  Future<void> getMeApi() async {
    try {
      isLoading = true;
      notifyListeners();

      final response = await ApiService().getRequest(
        ApiConstants.tenants,
        headers: _headers,
      );

      if (response.statusCode == 200) {
        companyResponse = CompanyResponse.fromJson(response.data);
        final data = companyResponse?.data;
        if (data != null) {
          companyNameController.text = data.name ?? '';
          clientCodeController.text = data.clientCode ?? '';
          officeLatitudeController.text = data.officeLat?.toString() ?? '';
          officeLongitudeController.text = data.officeLng?.toString() ?? '';
          geoFenceController.text = data.geoFenceRadiusMeters?.toString() ?? '';
          lateAfterController.text = data.lateAfterMinutes?.toString() ?? '';
        }
      } else {
        companyResponse = null;
      }
    } catch (e) {
      debugPrint('SETTING ERROR = $e');
      companyResponse = null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateCompany(String companyId) async {
    errorMessage = null;
    isLoading = true;
    notifyListeners();

    try {
      final body = {
        'name': companyNameController.text.trim(),
        'officeLat': double.tryParse(officeLatitudeController.text.trim()),
        'officeLng': double.tryParse(officeLongitudeController.text.trim()),
        'geoFenceRadiusMeters': int.tryParse(geoFenceController.text.trim()),
        'lateAfterMinutes':
            int.tryParse(lateAfterController.text.trim()) ?? 600,
      };
      final response = await ApiService().patchRequest(
        ApiConstants.tenants,
        data: body,
        headers: _headers,
      );
      if (response.statusCode == 200) {
        await getMeApi();
        return true;
      }
      errorMessage = response.data?['message'] ?? 'Failed to update company';
      return false;
    } catch (e) {
      debugPrint('UPDATE COMPANY ERROR = $e');
      errorMessage = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final c in [
      ..._profileFields,
      companyNameController,
      clientCodeController,
      officeLatitudeController,
      officeLongitudeController,
      geoFenceController,
      lateAfterController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }
}

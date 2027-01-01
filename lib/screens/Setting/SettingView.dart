import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/screens/Setting/Provider/Setting_Provider.dart';

import '../../app/routes.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/api_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/workforce_app_bar.dart';
import 'package:trackora/core/constants/App_Font.dart';

class SettingView extends StatelessWidget {
  const SettingView({super.key});

  @override
  Widget build(BuildContext context) {
    final settingProvider = context.watch<SettingProvider>();
    final data = settingProvider.companyResponse?.data;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Profile',
        showAction: false,
        onTap: () {},
      ),
      body: settingProvider.isLoading
          ? const AppLoaderOverlay()
          : Container(
        padding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 15),
              // Change Password Tile
              CommonSettingTile(
                icon: Icons.person_outline_rounded,
                title: 'My Profile',
                subtitle: 'View and manage your profile details',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.myProfile);
                },
              ),
              CommonSettingTile(
                icon: Icons.people_alt_outlined,
                title: 'Personal',
                subtitle:
                'View and manage your employees and Personal details',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.personalProfile);
                },
              ),
              CommonSettingTile(
                icon: Icons.location_on_outlined,
                title: 'Address',
                subtitle: 'View and manage present and permanent address',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.address);
                },
              ),
              CommonSettingTile(
                icon: Icons.record_voice_over_outlined,
                title: 'References',
                subtitle: 'Add and manage first and second reference',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.references);
                },
              ),
              CommonSettingTile(
                icon: Icons.emergency_outlined,
                title: 'Emergency Contact',
                subtitle: 'Add and manage emergency contact details',
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.emergencyContact,
                  );
                },
              ),
              CommonSettingTile(
                icon: Icons.school_outlined,
                title: 'Education',
                subtitle: 'Add and manage education details',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.education);
                },
              ),
              CommonSettingTile(
                icon: Icons.work_outline_rounded,
                title: 'Experience',
                subtitle: 'Add and manage past work experience',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.experience);
                },
              ),
              CommonSettingTile(
                icon: Icons.family_restroom_outlined,
                title: 'Family Details',
                subtitle: 'Add and manage your family member details',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.family);
                },
              ),
              CommonSettingTile(
                icon: Icons.people_outline_rounded,
                title: 'Relatives Details',
                subtitle:
                'Add and manage your relatives and their details',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.relatives);
                },
              ),
              CommonSettingTile(
                icon: Icons.health_and_safety_outlined,
                title: 'Insurance',
                subtitle: 'View and manage your insurance details',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.insurance);
                },
              ),
              CommonSettingTile(
                icon: Icons.business_outlined,
                title: 'Organisation & Policy',
                subtitle: 'View organisation details, posts, policies and shift patterns',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.organizationPolicy);
                },
              ),
              CommonSettingTile(
                icon: Icons.work_history_outlined,
                title: 'Past Employment',
                subtitle: 'View and manage previous employment details',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.pastEmployment);
                },
              ),
              const LanguageSettingTile(),
              //
              // CommonSettingTile(
              //   icon: Icons.lock_reset_rounded,
              //   title: 'Change Password',
              //   subtitle: 'Update your account password',
              //   onTap: () {
              //     Navigator.pushNamed(context, AppRoutes.changePassword);
              //   },
              // ),
              // CommonSettingTile(
              //   icon: Icons.password_rounded,
              //   title: 'Reset Password',
              //   subtitle: 'Set a new password for your account',
              //   onTap: () {
              //     final token = GetStorageData.readString(GetStorageData.token);
              //
              //     if (token == null || token.toString().isEmpty) {
              //       Fluttertoast.showToast(msg: 'Please log in again');
              //       return;
              //     }
              //
              //     Navigator.pushNamed(
              //       context,
              //       AppRoutes.resetPassword,
              //       arguments: token.toString(),
              //     );
              //   },
              // ),
              // CommonSettingTile(
              //   icon: Icons.privacy_tip_outlined,
              //   title: 'Privacy Policy',
              //   subtitle: 'Read how we collect and use your data',
              //   onTap: () => _openLink(
              //     'https://trackora.gelaiinfotech.com/privacy-policy',
              //   ),
              // ),
              // CommonSettingTile(
              //   icon: Icons.description_outlined,
              //   title: 'Terms & Conditions',
              //   subtitle: 'Read the terms for using Trackora',
              //   onTap: () =>
              //       _openLink('https://trackora.gelaiinfotech.com/terms'),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommonSettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const CommonSettingTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.textGrey.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 0),
        leading: Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            color: AppColors.appColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.appColor, size: 23),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1F2A30),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: AppColors.textGrey,
        ),
        onTap: onTap,
      ),
    );
  }
}
class LanguageDropdown extends StatefulWidget {
  const LanguageDropdown({super.key, this.onChanged});

  final ValueChanged<String>? onChanged; // e.g. update the app locale

  @override
  State<LanguageDropdown> createState() => _LanguageDropdownState();
}

class _LanguageDropdownState extends State<LanguageDropdown> {
  List<Map<String, dynamic>> _languages = [];
  String? _selected;
  bool _busy = true;

  // ApiService doesn't add the token by itself, so send it here
  Map<String, String> get _headers => {
    'Authorization':
    'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Map<String, dynamic> _parse(Response res) {
    final body = res.data;
    if (res.statusCode != 200 || body is! Map || body['success'] != true) {
      final message = body is Map ? body['message'] : null;
      throw Exception(message ?? 'Request failed (${res.statusCode})');
    }
    return Map<String, dynamic>.from(body);
  }

  // GET: load the options and the current language
  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final data = _parse(
        await ApiService().getRequest(
          ApiConstants.myLanguage,
          headers: _headers,
        ),
      )['data'];
      if (!mounted) return;
      setState(() {
        _languages = List<Map<String, dynamic>>.from(data['languages']);
        _selected = data['effective'];
      });
    } catch (e) {
      _showError('Could not load languages. $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // PUT: save the new choice, restore the old one if saving fails
  Future<void> _save(String? code) async {
    if (code == null || code == _selected) return;
    final previous = _selected;
    setState(() {
      _selected = code;
      _busy = true;
    });
    try {
      _parse(await ApiService().putRequest(
        ApiConstants.myLanguage,
        data: {'language': code},
        headers: _headers,
      ));
      if (mounted) widget.onChanged?.call(code);
    } catch (e) {
      if (mounted) setState(() => _selected = previous);
      _showError('Could not save the language. $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_languages.isEmpty) {
      return _busy
          ? const CircularProgressIndicator()
          : TextButton(onPressed: _load, child: const Text('Retry'));
    }

    return DropdownButton<String>(
      value: _selected,
      items: [
        for (final l in _languages)
          DropdownMenuItem(
            value: l['code'] as String,
            child: Text(l['name'] as String),
          ),
      ],
      onChanged: _busy ? null : _save,
    );
  }
}

/// Settings row styled like CommonSettingTile, with the dropdown on the right.
class LanguageSettingTile extends StatelessWidget {
  const LanguageSettingTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.textGrey.withValues(alpha: 0.12)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15),
        leading: Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            color: AppColors.appColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.language_rounded,
              color: AppColors.appColor, size: 23),
        ),
        title: const Text(
          'Language',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1F2A30),
          ),
        ),
        trailing: const LanguageDropdown(),
      ),
    );
  }
}
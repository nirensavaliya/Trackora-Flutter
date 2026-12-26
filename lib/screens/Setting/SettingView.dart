import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/screens/Setting/Provider/Setting_Provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/routes.dart';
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
        title: 'Settings',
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
                      icon: Icons.lock_reset_rounded,
                      title: 'Change Password',
                      subtitle: 'Update your account password',
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.changePassword);
                      },
                    ),

                    CommonSettingTile(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy Policy',
                      subtitle: 'Read how we collect and use your data',
                      onTap: () => _openLink(
                        'https://trackora.gelaiinfotech.com/privacy-policy',
                      ),
                    ),
                    CommonSettingTile(
                      icon: Icons.description_outlined,
                      title: 'Terms & Conditions',
                      subtitle: 'Read the terms for using Trackora',
                      onTap: () =>
                          _openLink('https://trackora.gelaiinfotech.com/terms'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.parse(url);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (opened) return;
    Fluttertoast.showToast(
      msg: 'Unable to open link',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.danger,
      textColor: Colors.white,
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

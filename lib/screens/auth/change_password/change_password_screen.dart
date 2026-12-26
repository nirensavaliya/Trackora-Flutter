import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';

import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/screens/auth/change_password/providers/change_password_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChangePasswordProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Change Password',
        showAction: false,
        onTap: () {},
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: provider.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Current Password'),

                const SizedBox(height: 8),

                _passwordField(
                  controller: provider.currentPasswordController,
                  hint: 'Enter current password',
                  obscure: provider.obscureCurrent,
                  toggle: provider.toggleCurrentPassword,
                  validator: provider.validateCurrentPassword,
                ),

                const SizedBox(height: 20),

                _label('New Password'),

                const SizedBox(height: 8),

                _passwordField(
                  controller: provider.newPasswordController,
                  hint: 'Enter new password',
                  obscure: provider.obscureNew,
                  toggle: provider.toggleNewPassword,
                  validator: provider.validateNewPassword,
                ),

                const SizedBox(height: 20),

                _label('Confirm Password'),

                const SizedBox(height: 8),

                _passwordField(
                  controller: provider.confirmPasswordController,
                  hint: 'Re-enter new password',
                  obscure: provider.obscureConfirm,
                  toggle: provider.toggleConfirmPassword,
                  validator: provider.validateConfirmPassword,
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: provider.isLoading
                        ? null
                        : () async {
                            FocusScope.of(context).unfocus();

                            final success = await context
                                .read<ChangePasswordProvider>()
                                .changePassword();

                            if (!context.mounted) return;

                            Fluttertoast.showToast(
                              msg: success
                                  ? 'Password changed successfully'
                                  : context
                                            .read<ChangePasswordProvider>()
                                            .errorMessage ??
                                        'Please check your password details',
                              backgroundColor: success
                                  ? AppColors.appColor
                                  : Colors.red.shade700,
                              textColor: Colors.white,
                              toastLength: Toast.LENGTH_LONG,
                            );

                            if (success) {
                              Navigator.pop(context);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.appColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.appColor.withValues(
                        alpha: 0.6,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: provider.isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Update Password',
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsBold,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 17,
                      color: AppColors.appColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your new password should be different from your current password.',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 11,
                          color: Colors.grey,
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

  Widget _label(String text) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: FontFamily.poppinsBold,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textGrey,
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback toggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      style: TextStyle(
        fontFamily: FontFamily.poppinsSemiBold,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: FontFamily.poppinsRegular,
          fontSize: 12,
          color: Colors.grey,
        ),
        prefixIcon: Icon(
          Icons.lock_outline_rounded,
          color: AppColors.appColor,
          size: 20,
        ),
        suffixIcon: IconButton(
          onPressed: toggle,
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: Colors.grey,
            size: 20,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: AppColors.appColor, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Colors.red),
        ),
      ),
    );
  }
}

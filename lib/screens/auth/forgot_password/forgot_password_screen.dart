import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';

import '../providers/login_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  static const _dark = Color(0xFF14504A);

  @override
  Widget build(BuildContext context) {
    final login = context.watch<LoginProvider>();
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F7F6),
        body: SizedBox.expand(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Stack(
              children: [
                RepaintBoundary(child: _header(context, login, top)),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, top + 230, 20, 24),
                  child: _formCard(context, login),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circle(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );

  Widget _header(BuildContext context, LoginProvider login, double top) {
    return Container(
      width: double.infinity,
      height: top + 280,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF38847C), _dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Stack(
        children: [
          Positioned(top: -50, right: -40, child: _circle(170, 0.08)),
          Positioned(top: 80, right: 40, child: _circle(60, 0.07)),
          Positioned(bottom: -60, left: -50, child: _circle(160, 0.06)),
          Padding(
            padding: EdgeInsets.fromLTRB(24, top + 12, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Material(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      login.forgotPasswordEmail.clear();
                      Navigator.pop(context);
                    },
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your registered email address.\n'
                  'We will help you reset your password.',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 13,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard(BuildContext context, LoginProvider login) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.appColor.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_reset_rounded,
                color: AppColors.appColor,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Email Address',
            style: TextStyle(
              fontFamily: FontFamily.poppinsBold,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: login.forgotPasswordEmail,
            keyboardType: TextInputType.emailAddress,
            cursorColor: AppColors.appColor,
            style: TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 14,
              color: const Color(0xFF1F2937),
            ),
            decoration: InputDecoration(
              hintText: 'Enter registered email',
              hintStyle: TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 13,
                color: const Color(0xFF9CA3AF),
              ),
              prefixIcon: const Icon(
                Icons.mail_outline_rounded,
                color: AppColors.appColor,
                size: 20,
              ),
              filled: true,
              fillColor: const Color(0xFFF5F9F8),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              enabledBorder: border(const Color(0xFFE3ECEA)),
              focusedBorder: border(AppColors.appColor, 1.6),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: login.isForgotPasswordLoading
                  ? null
                  : () => login.forgotPassword(context),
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
              child: login.isForgotPasswordLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Forgot Password',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

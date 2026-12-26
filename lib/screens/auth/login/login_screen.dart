import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:trackora/app/routes.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/constants/app_images.dart';
import '../providers/login_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  static const _dark = Color(0xFF14504A);
  static const _teal = Color(0xFF38847C);

  @override
  Widget build(BuildContext context) {
    final login = context.watch<LoginProvider>();
    // paddingOf: keyboard ke har frame par rebuild nahi hoga
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // teal header hai, isliye status bar icons white
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F7F6),
        body: Stack(
          // poori screen bharo, tabhi loader niche tak aayega
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Stack(
                children: [
                  RepaintBoundary(child: _Header(topPadding: top)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, top + 210, 20, 24),
                    child: Column(
                      children: [
                        _formCard(context, login),
                        const SizedBox(height: 22),
                        _signUpText(context),
                        /*const Row(
                        children: [
                          Expanded(child: Divider(color: Color(0xFFD7DEDC))),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'or continue with',
                              style: TextStyle(
                                fontFamily: FontFamily.interRegular,
                                color: AppColors.textGrey,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: Color(0xFFD7DEDC))),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () {},
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.textDark,
                            side: const BorderSide(color: Color(0xFFE2E6E5)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _GoogleMark(),
                              SizedBox(width: 10),
                              Text(
                                'Sign in with Google',
                                style: TextStyle(
                                  fontFamily: FontFamily.poppinsSemiBold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),*/
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (login.isLoading)
              const Positioned.fill(child: AppLoaderOverlay()),
          ],
        ),
      ),
    );
  }

  Widget _formCard(BuildContext context, LoginProvider login) {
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
      child: Form(
        key: login.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sign in',
              style: TextStyle(
                fontFamily: FontFamily.poppinsBold,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 18),
            // _RoleSelector(
            //   selected: login.selectedRole,
            //   onSelected: login.selectRole,
            // ),
            // const SizedBox(height: 24),
            _LabeledField(
              label: 'Client Code',
              controller: login.clientCode,
              icon: Icons.badge_outlined,
              hintText: 'Enter client code',
              keyboardType: TextInputType.text,
              validator: login.validateClientCode,
            ),
            const SizedBox(height: 16),
            _LabeledField(
              label: 'Email Address',
              controller: login.email,
              icon: Icons.mail_outline_rounded,
              hintText: 'Enter your email',
              keyboardType: TextInputType.emailAddress,
              validator: login.validateEmail,
            ),
            const SizedBox(height: 16),
            _LabeledField(
              label: 'Password',
              controller: login.password,
              icon: Icons.lock_outline_rounded,
              hintText: 'Enter your password',
              obscure: login.obscure,
              suffix: IconButton(
                onPressed: login.toggleObscure,
                icon: Icon(
                  login.obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textGrey,
                  size: 20,
                ),
              ),
              validator: login.validatePassword,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: login.isLoading
                    ? null
                    : () {
                        Navigator.pushNamed(context, AppRoutes.forgotPassword);
                      },
                style: TextButton.styleFrom(
                  foregroundColor: _teal,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _teal,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            _LoginButton(
              label: login.isLoading ? 'Login....' : 'Login',
              isLoading: login.isLoading,
              onTap: () => login.onLogin(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _signUpText(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'New company? ',
          style: TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 13,
            color: const Color(0xff6B7280),
          ),
        ),
        GestureDetector(
          onTap: () {
            Navigator.pushNamed(context, AppRoutes.signUpScreen);
          },
          child: Text(
            'Create an account',
            style: TextStyle(
              fontFamily: FontFamily.poppinsBold,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: const Color(0xff1B6B63),
            ),
          ),
        ),
      ],
    );
  }
}

/// Teal gradient header: logo aur welcome text
class _Header extends StatelessWidget {
  const _Header({required this.topPadding});

  final double topPadding;

  Widget _circle(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: topPadding + 260,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF38847C), Color(0xFF14504A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Stack(
        children: [
          Positioned(top: -50, right: -40, child: _circle(170, 0.08)),
          Positioned(top: 60, right: 50, child: _circle(60, 0.07)),
          Positioned(bottom: -60, left: -50, child: _circle(160, 0.06)),
          Padding(
            padding: EdgeInsets.fromLTRB(26, topPadding + 24, 26, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Image.asset(
                        AppImages.splashLogo,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'TRACKORA',
                      style: TextStyle(
                        fontFamily: FontFamily.cinzelDecorativeBold,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Text(
                  'Welcome back',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sign in to continue to Trackora',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({
    required this.label,
    required this.isLoading,
    required this.onTap,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF38847C), Color(0xFF1B6B63)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B6B63).withValues(alpha: 0.35),
            offset: const Offset(0, 8),
            blurRadius: 18,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          borderRadius: BorderRadius.circular(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              if (!isLoading) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({required this.selected, required this.onSelected});

  final LoginRole selected;
  final ValueChanged<LoginRole> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 45,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE5E7EB).withValues(alpha: 0.90),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, 1),
            blurRadius: 2,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          _RoleChip(
            label: 'Admin',
            icon: Icons.groups_outlined,
            selected: selected == LoginRole.admin,
            onTap: () => onSelected(LoginRole.admin),
            showDividerAfter:
                selected != LoginRole.admin && selected != LoginRole.hr,
          ),
          _RoleChip(
            label: 'HR',
            icon: Icons.groups_outlined,
            selected: selected == LoginRole.hr,
            onTap: () => onSelected(LoginRole.hr),
            showDividerAfter:
                selected != LoginRole.hr && selected != LoginRole.user,
          ),
          _RoleChip(
            label: 'User',
            icon: Icons.person_outline_rounded,
            selected: selected == LoginRole.user,
            onTap: () => onSelected(LoginRole.user),
            showDividerAfter: false,
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.showDividerAfter,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool showDividerAfter;

  static const _selectedBg = Color(0xFF3D9489);
  static const _unselectedFg = Color(0xFF374151);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          alignment: Alignment.centerRight,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              height: 38,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: selected ? _selectedBg : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          offset: const Offset(0, 1),
                          blurRadius: 2,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? Colors.white : _unselectedFg,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: FontFamily.interFor(
                          selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: selected ? Colors.white : _unselectedFg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showDividerAfter)
              Positioned(
                right: 0,
                top: 6,
                bottom: 6,
                child: Container(width: 1, color: const Color(0xFFE5E7EB)),
              ),
          ],
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    required this.icon,
    required this.validator,
    this.hintText,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? Function(String?) validator;
  final String? hintText;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xff374151),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          cursorColor: AppColors.appColor,
          style: TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Color(0xff1F2937),
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: const Color(0xff9CA3AF),
            ),
            prefixIcon: Icon(icon, color: AppColors.appColor, size: 20),
            suffixIcon: suffix,
            filled: true,
            fillColor: const Color(0xFFF5F9F8),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE3ECEA)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.appColor,
                width: 1.6,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD32F2F)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFD32F2F),
                width: 1.6,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

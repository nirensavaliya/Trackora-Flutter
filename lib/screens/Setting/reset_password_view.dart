import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/api_service.dart';
import '../../core/constants/app_colors.dart';

class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({super.key, this.token});

  final String? token; // from the reset link or the previous screen

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
  bool _busy = false;

  /// Token is never shown on screen. It comes from the constructor,
  /// or else from the route arguments.
  String get _token {
    final direct = widget.token?.trim() ?? '';
    if (direct.isNotEmpty) return direct;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String) return args.trim();
    if (args is Map) return args['token']?.toString().trim() ?? '';
    return '';
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final token = _token;
    if (token.isEmpty) {
      _showMessage('Reset link is invalid. Please request a new one.');
      return;
    }

    setState(() => _busy = true);
    try {
      final response = await ApiService().postRequest(
        ApiConstants.resetPassword,
        data: {'token': token, 'password': _password.text},
      );
      if (!mounted) return;
      final body = response.data;
      if (response.statusCode == 200 &&
          body is Map &&
          body['success'] == true) {
        _showMessage('Password reset. Please log in.');
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.loginScreen,
          (route) => false,
        );
      } else {
        final message = body is Map ? body['message'] : null;
        _showMessage(message?.toString() ?? 'Could not reset the password');
      }
    } catch (e) {
      debugPrint('Reset password failed: $e');
      if (mounted) _showMessage('Could not reset the password');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _decoration(String label, {Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        suffixIcon: suffix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(title: const Text('Reset password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(15),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _password,
                obscureText: _hide,
                decoration: _decoration(
                  'New password',
                  suffix: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) =>
                    (v ?? '').length < 8 ? 'Use at least 8 characters' : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _confirm,
                obscureText: _hide,
                decoration: _decoration('Confirm password'),
                validator: (v) =>
                    v != _password.text ? 'Passwords do not match' : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(_busy ? 'Resetting...' : 'Reset password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

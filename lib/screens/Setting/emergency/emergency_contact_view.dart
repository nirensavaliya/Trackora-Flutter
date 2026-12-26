import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/emergency_contact_model.dart';
import 'package:trackora/screens/Setting/Provider/emergency_contact_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class EmergencyContactView extends StatefulWidget {
  const EmergencyContactView({super.key});

  @override
  State<EmergencyContactView> createState() => _EmergencyContactViewState();
}

class _Controllers {
  final name = TextEditingController();
  final email = TextEditingController();
  final mobile = TextEditingController();
  final address = TextEditingController();

  void fill(EmergencyContact c) {
    name.text = c.name;
    email.text = c.email;
    mobile.text = c.mobile;
    address.text = c.address;
  }

  void sync(EmergencyContact c) {
    c
      ..name = name.text
      ..email = email.text
      ..mobile = mobile.text
      ..address = address.text;
  }

  void dispose() {
    name.dispose();
    email.dispose();
    mobile.dispose();
    address.dispose();
  }
}

class _EmergencyContactViewState extends State<EmergencyContactView> {
  final _primary = _Controllers();
  final _secondary = _Controllers();
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _primary.dispose();
    _secondary.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final provider = context.read<EmergencyContactProvider>();
    await provider.load();
    if (!mounted) return;
    _fill(provider);
  }

  void _fill(EmergencyContactProvider provider) {
    _primary.fill(provider.primary);
    _secondary.fill(provider.secondary);
    _filled = true;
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

  void _toast(String message, {bool error = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: error ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final provider = context.read<EmergencyContactProvider>();
    _primary.sync(provider.primary);
    _secondary.sync(provider.secondary);
    final error = await provider.save();
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Both contacts saved');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmergencyContactProvider>();
    if (!_filled && !provider.isLoading && provider.isLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_filled) _fill(provider);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Emergency Contact',
        showAction: false,
        onTap: null,
      ),
      bottomNavigationBar: _saveBar(provider),
      body: Stack(
        children: [
          if (provider.errorMessage != null && !provider.isLoaded)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    provider.errorMessage!,
                    textAlign: TextAlign.center,
                    style: _text(14, weight: FontWeight.w600),
                  ),
                  TextButton(
                    onPressed: _load,
                    child: Text(
                      'Try again',
                      style: _text(
                        14,
                        weight: FontWeight.w700,
                        color: AppColors.appColor,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(16),
              children: [
                _card(
                  title: 'Primary Contact',
                  subtitle: 'Main person to reach in an emergency',
                  icon: Icons.person_outline_rounded,
                  controllers: _primary,
                  provider: provider,
                  isPrimary: true,
                ),
                const SizedBox(height: 16),
                _card(
                  title: 'Secondary Contact',
                  subtitle: 'Backup contact if primary is unavailable',
                  icon: Icons.people_alt_outlined,
                  controllers: _secondary,
                  provider: provider,
                  isPrimary: false,
                ),
              ],
            ),
          if (provider.isLoading || provider.isSaving) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _saveBar(EmergencyContactProvider provider) {
    final busy = provider.isLoading || provider.isSaving || !provider.isLoaded;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                provider.saved
                    ? '✓ All changes saved'
                    : 'Saves both Primary and Secondary contact',
                style: _text(
                  12,
                  weight: FontWeight.w700,
                  color: provider.saved ? AppColors.appColor : AppColors.muted,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: busy ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Save both contacts',
                    style: _text(
                      15,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({
    required String title,
    required String subtitle,
    required IconData icon,
    required _Controllers controllers,
    required EmergencyContactProvider provider,
    required bool isPrimary,
  }) {
    final contact = isPrimary ? provider.primary : provider.secondary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.appColor.withValues(alpha: 0.1),
                child: Icon(icon, color: AppColors.appColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _text(16, weight: FontWeight.w800)),
                    Text(subtitle, style: _text(12, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: AppColors.border),
          _field('Full name', 'Enter full name', controllers.name, provider),
          _field(
            'Mobile number',
            'Enter mobile number',
            controllers.mobile,
            provider,
            keyboard: TextInputType.phone,
          ),
          _field(
            'Email',
            'name@example.com',
            controllers.email,
            provider,
            keyboard: TextInputType.emailAddress,
          ),
          _dropdown(
            label: 'Relation',
            hint: 'Select relation',
            value: contact.relationId,
            options: provider.relations,
            onChanged: (id) {
              if (id != null) {
                provider.changeRelation(id, isPrimary: isPrimary);
              }
            },
          ),
          _field(
            'Address',
            'House no., street, area',
            controllers.address,
            provider,
            keyboard: TextInputType.multiline,
            lines: 3,
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller,
    EmergencyContactProvider provider, {
    TextInputType? keyboard,
    int lines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboard,
            minLines: lines,
            maxLines: lines,
            onChanged: (_) => provider.markEdited(),
            style: _text(14, weight: FontWeight.w600),
            decoration: _decoration(hint),
          ),
        ],
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String hint,
    required String value,
    required List<RelationOption> options,
    required ValueChanged<String?>? onChanged,
  }) {
    final selected = options.any((option) => option.id == value) ? value : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey('$label-$selected-${options.length}'),
            initialValue: selected,
            isExpanded: true,
            hint: Text(
              hint,
              overflow: TextOverflow.ellipsis,
              style: _text(13, color: AppColors.muted),
            ),
            style: _text(14, weight: FontWeight.w600),
            decoration: _decoration(),
            items: [
              for (final option in options)
                DropdownMenuItem(
                  value: option.id,
                  child: Text(option.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration([String? hint]) {
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: _text(13, color: AppColors.muted),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: outline(AppColors.border),
      enabledBorder: outline(AppColors.border),
      disabledBorder: outline(AppColors.border),
      focusedBorder: outline(AppColors.appColor, 1.5),
    );
  }
}

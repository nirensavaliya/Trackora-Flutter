import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/reference_model.dart';
import 'package:trackora/screens/Setting/Provider/reference_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class ReferencesView extends StatefulWidget {
  const ReferencesView({super.key});

  @override
  State<ReferencesView> createState() => _ReferencesViewState();
}

class _Controllers {
  final name = TextEditingController();
  final mobile = TextEditingController();
  final address = TextEditingController();

  void fill(ReferenceBlock block) {
    name.text = block.name;
    mobile.text = block.mobile;
    address.text = block.address;
  }

  void sync(ReferenceBlock block) {
    block
      ..name = name.text
      ..mobile = mobile.text
      ..address = address.text;
  }

  void dispose() {
    name.dispose();
    mobile.dispose();
    address.dispose();
  }
}

class _ReferencesViewState extends State<ReferencesView> {
  final _first = _Controllers();
  final _second = _Controllers();
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final provider = context.read<ReferenceProvider>();
    await provider.load();
    if (!mounted) return;
    _fill(provider);
  }

  void _fill(ReferenceProvider provider) {
    _first.fill(provider.first);
    _second.fill(provider.second);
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
    final provider = context.read<ReferenceProvider>();
    _first.sync(provider.first);
    _second.sync(provider.second);
    final error = await provider.save();
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('References saved');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReferenceProvider>();
    if (!_filled && !provider.isLoading && provider.isLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_filled) _fill(provider);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'References',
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
                  title: 'First Reference',
                  subtitle: 'Primary person who can vouch for you',
                  icon: Icons.person_outline_rounded,
                  controllers: _first,
                  provider: provider,
                  isFirst: true,
                ),
                const SizedBox(height: 16),
                _card(
                  title: 'Second Reference',
                  subtitle: 'Another person who can vouch for you',
                  icon: Icons.people_alt_outlined,
                  controllers: _second,
                  provider: provider,
                  isFirst: false,
                ),
              ],
            ),
          if (provider.isLoading || provider.isSaving) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _saveBar(ReferenceProvider provider) {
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
                    : 'Saves both First and Second reference',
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
                    'Save',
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
    required ReferenceProvider provider,
    required bool isFirst,
  }) {
    final block = isFirst ? provider.first : provider.second;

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
          _dropdown(
            label: 'Type',
            hint: 'Select',
            value: block.type,
            isFirst: isFirst,
            provider: provider,
          ),
          _field('Name', 'Enter name', controllers.name, provider),
          _field(
            'Mobile',
            'Enter mobile number',
            controllers.mobile,
            provider,
            keyboard: TextInputType.phone,
          ),
          _field(
            'Address',
            'Enter address',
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
    ReferenceProvider provider, {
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
    required bool isFirst,
    required ReferenceProvider provider,
  }) {
    final selected = ReferenceProvider.types.any((option) => option.id == value)
        ? value
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey('$label-$isFirst-$selected'),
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
              for (final option in ReferenceProvider.types)
                DropdownMenuItem(
                  value: option.id,
                  child: Text(option.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (type) {
              if (type != null) {
                provider.changeType(type, isFirst: isFirst);
              }
            },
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

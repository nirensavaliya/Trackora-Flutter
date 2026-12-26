import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/address_model.dart';
import 'package:trackora/screens/Setting/Provider/address_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class AddressView extends StatefulWidget {
  const AddressView({super.key});

  @override
  State<AddressView> createState() => _AddressViewState();
}

class _AddressViewState extends State<AddressView> {
  final _presentName = TextEditingController();
  final _presentAddress = TextEditingController();
  final _presentPin = TextEditingController();
  final _presentMobile = TextEditingController();
  final _presentEmail = TextEditingController();
  final _permanentName = TextEditingController();
  final _permanentAddress = TextEditingController();
  final _permanentPin = TextEditingController();
  final _permanentMobile = TextEditingController();
  final _permanentEmail = TextEditingController();
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _presentName.dispose();
    _presentAddress.dispose();
    _presentPin.dispose();
    _presentMobile.dispose();
    _presentEmail.dispose();
    _permanentName.dispose();
    _permanentAddress.dispose();
    _permanentPin.dispose();
    _permanentMobile.dispose();
    _permanentEmail.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final provider = context.read<AddressProvider>();
    await provider.load();
    if (!mounted) return;
    _fill(provider);
  }

  void _fill(AddressProvider provider) {
    _presentName.text = provider.present.name;
    _presentAddress.text = provider.present.address;
    _presentPin.text = provider.present.pinCode;
    _presentMobile.text = provider.present.mobileNo;
    _presentEmail.text = provider.present.email;
    _permanentName.text = provider.permanent.name;
    _permanentAddress.text = provider.permanent.address;
    _permanentPin.text = provider.permanent.pinCode;
    _permanentMobile.text = provider.permanent.mobileNo;
    _permanentEmail.text = provider.permanent.email;
    _filled = true;
  }

  void _sync(AddressProvider provider) {
    provider.present
      ..name = _presentName.text
      ..address = _presentAddress.text
      ..pinCode = _presentPin.text
      ..mobileNo = _presentMobile.text
      ..email = _presentEmail.text;
    provider.permanent
      ..name = _permanentName.text
      ..address = _permanentAddress.text
      ..pinCode = _permanentPin.text
      ..mobileNo = _permanentMobile.text
      ..email = _permanentEmail.text;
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
    final provider = context.read<AddressProvider>();
    _sync(provider);
    final error = await provider.save();
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Both addresses saved');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AddressProvider>();
    if (!_filled && !provider.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_filled) _fill(provider);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Address',
        showAction: false,
        onTap: null,
      ),
      bottomNavigationBar: _saveBar(provider),
      body: Stack(
        children: [
          ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(16),
            children: [
              _card(
                title: 'Present Address',
                subtitle: 'Where you live now',
                icon: Icons.location_on_outlined,
                name: _presentName,
                address: _presentAddress,
                pin: _presentPin,
                mobile: _presentMobile,
                email: _presentEmail,
                block: provider.present,
                states: provider.presentStates,
                cities: provider.presentCities,
                present: true,
                provider: provider,
              ),
              const SizedBox(height: 16),
              _card(
                title: 'Permanent Address',
                subtitle: 'Your home address on official records',
                icon: Icons.home_outlined,
                name: _permanentName,
                address: _permanentAddress,
                pin: _permanentPin,
                mobile: _permanentMobile,
                email: _permanentEmail,
                block: provider.permanent,
                states: provider.permanentStates,
                cities: provider.permanentCities,
                present: false,
                provider: provider,
              ),
            ],
          ),
          if (provider.isLoading || provider.isSaving) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _saveBar(AddressProvider provider) {
    final busy = provider.isLoading || provider.isSaving;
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
                    : 'Saves both Present and Permanent address',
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
                    'Save both addresses',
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
    required TextEditingController name,
    required TextEditingController address,
    required TextEditingController pin,
    required TextEditingController mobile,
    required TextEditingController email,
    required AddressBlock block,
    required List<LocationOption> states,
    required List<LocationOption> cities,
    required bool present,
    required AddressProvider provider,
  }) {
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
          _field('Full name', 'Enter full name', name, provider),
          _field(
            'Mobile number',
            'Enter mobile number',
            mobile,
            provider,
            keyboard: TextInputType.phone,
          ),
          _field(
            'Email',
            'name@example.com',
            email,
            provider,
            keyboard: TextInputType.emailAddress,
          ),
          _field(
            'Address',
            'House no., street, area',
            address,
            provider,
            keyboard: TextInputType.multiline,
            lines: 3,
          ),
          _dropdown(
            label: 'Country',
            hint: 'Select country',
            value: block.countryId,
            options: provider.countries,
            onChanged: (value) {
              if (value != null) {
                provider.changeCountry(value, present: present);
              }
            },
          ),
          _dropdown(
            label: 'State',
            hint: block.countryId.isEmpty
                ? 'Select country first'
                : 'Select state',
            value: block.stateId,
            options: states,
            onChanged: block.countryId.isEmpty
                ? null
                : (value) {
                    if (value != null) {
                      provider.changeState(value, present: present);
                    }
                  },
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _dropdown(
                  label: 'City',
                  hint: block.stateId.isEmpty ? 'State first' : 'Select city',
                  value: block.cityId,
                  options: cities,
                  onChanged: block.stateId.isEmpty
                      ? null
                      : (value) {
                          if (value != null) {
                            provider.changeCity(value, present: present);
                          }
                        },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _field(
                  'PIN code',
                  'PIN code',
                  pin,
                  provider,
                  keyboard: TextInputType.number,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller,
    AddressProvider provider, {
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
    required List<LocationOption> options,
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

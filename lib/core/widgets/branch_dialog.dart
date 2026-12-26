import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/company_settings_model.dart';

import '../../screens/company_setting/providers/branch_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

const _fieldStyle = TextStyle(
  fontFamily: FontFamily.poppinsMedium,
  fontSize: 14,
  color: Color(0xFF1F2A30),
);

const _labelStyle = TextStyle(
  fontFamily: FontFamily.poppinsSemiBold,
  fontSize: 12,
  color: Color(0xFF1F2A30),
);

InputDecoration _decoration({String? hint}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(
    fontFamily: FontFamily.poppinsRegular,
    fontSize: 13,
    color: AppColors.textGrey,
  ),
  errorStyle: const TextStyle(
    fontFamily: FontFamily.poppinsRegular,
    fontSize: 12,
    color: AppColors.danger,
  ),
  filled: true,
  fillColor: const Color(0xFFF5F8F7),
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Color(0xFFE2E8E6)),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Color(0xFFE2E8E6)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.appColor),
  ),
);

/// Kholne se pehle `provider.initForm(branch)` call hona chahiye.
class BranchFormDialog extends StatefulWidget {
  const BranchFormDialog({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final BranchProvider provider;
  final bool isEdit;

  @override
  State<BranchFormDialog> createState() => _BranchFormDialogState();
}

class _BranchFormDialogState extends State<BranchFormDialog> {
  final _formKey = GlobalKey<FormState>();

  BranchProvider get _p => widget.provider;

  Future<void> _save() async {
    if (_p.isSaving || !_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final error = await _p.save();
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      Fluttertoast.showToast(
        msg: error,
        backgroundColor: AppColors.danger,
        textColor: Colors.white,
      );
    }
  }

  Future<void> _useGps() async {
    final error = await _p.useMyGps();
    if (!mounted || error == null) return;
    Fluttertoast.showToast(
      msg: error,
      backgroundColor: AppColors.danger,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _p,
      builder: (context, _) => PopScope(
        canPop: !_p.isSaving,
        child: Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.isEdit ? 'Edit branch' : 'New branch',
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsBold,
                          fontSize: 18,
                          color: AppColors.appColor,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _p.isSaving
                          ? null
                          : () => Navigator.pop(context, false),
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: AppColors.textGrey,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                  child: Form(key: _formKey, child: _fields()),
                ),
              ),
              _buttons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(
          _labelled('Name', _textField(_p.nameController, 'Branch name')),
          _labelled('Code', _textField(_p.codeController, 'Code', caps: true)),
        ),
        _labelled(
          'Address',
          _textField(_p.addressController, 'Address', requiredField: false),
        ),
        const SizedBox(height: 12),
        _row(
          _labelled(
            'City',
            _textField(_p.cityController, 'City', requiredField: false),
          ),
          _labelled('State', _stateDropdown(_p.stateCode, _p.setStateCode)),
        ),
        _labelled(
          'PT state',
          _stateDropdown(_p.ptStateCode, _p.setPtStateCode),
        ),
        const SizedBox(height: 14),
        const Text(
          'Location',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 14,
            color: Color(0xFF1F2A30),
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 210,
            child: _BranchMap(
              target: _p.mapTarget,
              hasPin: _p.hasPin,
              radiusMeters: _p.radiusMeters,
              focus: _p.mapFocus,
              onTap: _p.isSaving ? null : _p.setPin,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _p.hasPin
              ? 'Lat ${_p.lat!.toStringAsFixed(6)}   Lng ${_p.lng!.toStringAsFixed(6)}'
              : 'Tap the map to drop a pin',
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 12,
            color: AppColors.textGrey,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _p.isSaving || _p.locating ? null : _useGps,
                icon: _p.locating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded, size: 18),
                label: const Text(
                  'Use my GPS',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 13,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.appColor,
                  side: const BorderSide(color: AppColors.appColor),
                  minimumSize: const Size.fromHeight(42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: _p.isSaving ? null : _p.clearPinAndFence,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                  minimumSize: const Size.fromHeight(42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Clear pin & fence',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _labelled(
          'Geo-fence radius (meters)',
          TextFormField(
            controller: _p.radiusController,
            readOnly: _p.isSaving,
            style: _fieldStyle,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: _p.radiusChanged,
            decoration: _decoration(hint: 'Meters'),
          ),
        ),
      ],
    );
  }

  Widget _row(Widget left, Widget right) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 10),
        Expanded(child: right),
      ],
    ),
  );

  Widget _labelled(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: _labelStyle),
      const SizedBox(height: 5),
      field,
    ],
  );

  Widget _textField(
    TextEditingController controller,
    String hint, {
    bool caps = false,
    bool requiredField = true,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: _p.isSaving,
      style: _fieldStyle,
      textCapitalization: caps
          ? TextCapitalization.characters
          : TextCapitalization.words,
      decoration: _decoration(hint: hint),
      validator: requiredField
          ? (v) => (v ?? '').trim().isEmpty ? 'Required' : null
          : null,
    );
  }

  Widget _stateDropdown(String? value, void Function(String?) onChanged) {
    final codes = {for (final s in _p.states) s.code};
    final selected = value != null && codes.contains(value) ? value : null;
    return InputDecorator(
      decoration: _decoration().copyWith(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          hint: const Text(
            'State...',
            style: TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 13,
              color: AppColors.textGrey,
            ),
          ),
          dropdownColor: Colors.white,
          style: _fieldStyle,
          items: [
            for (final BranchState state in _p.states)
              DropdownMenuItem(
                value: state.code,
                child: Text(state.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _p.isSaving ? null : onChanged,
        ),
      ),
    );
  }

  Widget _buttons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _p.isSaving
                  ? null
                  : () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.appColor,
                side: const BorderSide(color: AppColors.appColor),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _p.isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.appColor,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _p.isSaving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 14,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchMap extends StatefulWidget {
  const _BranchMap({
    required this.target,
    required this.hasPin,
    required this.radiusMeters,
    required this.focus,
    required this.onTap,
  });

  final LatLng target;
  final bool hasPin;
  final double? radiusMeters;
  final int focus;
  final void Function(LatLng point)? onTap;

  @override
  State<_BranchMap> createState() => _BranchMapState();
}

class _BranchMapState extends State<_BranchMap> {
  GoogleMapController? _controller;
  bool _ready = false;

  @override
  void didUpdateWidget(covariant _BranchMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focus != widget.focus) {
      _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(widget.target, 15.4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GoogleMap(
          mapType: MapType.normal,
          initialCameraPosition: CameraPosition(
            target: widget.target,
            zoom: 15.4,
          ),
          markers: {
            if (widget.hasPin)
              Marker(
                markerId: const MarkerId('branch'),
                position: widget.target,
              ),
          },
          circles: {
            if (widget.hasPin && widget.radiusMeters != null)
              Circle(
                circleId: const CircleId('geofence'),
                center: widget.target,
                radius: widget.radiusMeters!,
                fillColor: AppColors.appColor.withValues(alpha: 0.15),
                strokeColor: AppColors.appColor,
                strokeWidth: 3,
              ),
          },
          myLocationButtonEnabled: false,
          myLocationEnabled: false,
          zoomControlsEnabled: false,
          compassEnabled: false,
          mapToolbarEnabled: false,
          rotateGesturesEnabled: false,
          tiltGesturesEnabled: false,
          onTap: widget.onTap,
          onMapCreated: (controller) async {
            _controller = controller;
            await Future<void>.delayed(const Duration(milliseconds: 250));
            if (!mounted) return;
            await controller.animateCamera(
              CameraUpdate.newLatLngZoom(widget.target, 15.4),
            );
            if (mounted) setState(() => _ready = true);
          },
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(
              () => EagerGestureRecognizer(),
            ),
          },
        ),
        if (!_ready)
          const ColoredBox(
            color: Color(0xFFE8EEEE),
            child: Center(child: AppLoader(size: 48)),
          ),
      ],
    );
  }
}

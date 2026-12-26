import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/shift_dialog.dart';
import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/shift_model.dart';
import '../providers/shift_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class ShiftView extends StatefulWidget {
  const ShiftView({super.key});

  @override
  State<ShiftView> createState() => _ShiftViewState();
}

class _ShiftViewState extends State<ShiftView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ShiftProvider>();
      provider.search('');
      provider.setFilter(ShiftFilter.all);
      provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm([Shift? shift]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<ShiftProvider>()..initForm(shift);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          ShiftFormDialog(provider: provider, isEdit: shift != null),
    );
    if (saved == true) {
      Fluttertoast.showToast(
        msg: shift == null ? 'Shift added' : 'Shift updated',
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(title: 'Shifts', showAction: false, onTap: () {}),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New shift',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 14),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 10),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: provider.search,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 14,
                        color: Color(0xFF1F2A30),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search shifts',
                        hintStyle: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 14,
                          color: AppColors.textGrey,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        enabledBorder: _border(
                          AppColors.textGrey.withValues(alpha: 0.20),
                        ),
                        focusedBorder: _border(AppColors.appColor),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.textGrey.withValues(alpha: 0.20),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<ShiftFilter>(
                          value: provider.filter,
                          isExpanded: true,
                          dropdownColor: Colors.white,
                          style: const TextStyle(
                            fontFamily: FontFamily.poppinsMedium,
                            fontSize: 14,
                            color: Color(0xFF1F2A30),
                          ),
                          items: [
                            for (final f in ShiftFilter.values)
                              DropdownMenuItem(value: f, child: Text(f.label)),
                          ],
                          onChanged: (f) {
                            if (f != null) provider.setFilter(f);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildList(provider)),
            ],
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  Widget _buildList(ShiftProvider provider) {
    final items = provider.items;

    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: provider.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(15, 0, 15, 90),
        children: [
          if (provider.error != null) ...[
            const SizedBox(height: 30),
            Text(
              provider.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 13,
                color: AppColors.danger,
              ),
            ),
            TextButton(
              onPressed: provider.load,
              child: const Text(
                'Retry',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  color: AppColors.appColor,
                ),
              ),
            ),
          ] else if (items.isEmpty && !provider.isLoading) ...[
            const SizedBox(height: 60),
            const Text(
              'No shifts found',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 14,
                color: AppColors.textGrey,
              ),
            ),
          ],
          for (final shift in items)
            _ShiftCard(shift: shift, onEdit: () => _openForm(shift)),
        ],
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.shift, required this.onEdit});

  final Shift shift;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final timing =
        '${parseTime(shift.startTime).format(context)} – '
        '${parseTime(shift.endTime).format(context)}'
        '${shift.isNightShift ? ' (next day)' : ''}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 6,
                backgroundColor: colourFromHex(shift.colour),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${shift.name} (${shift.code})',
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 15,
                    color: Color(0xFF1F2A30),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: Icon(Icons.edit_outlined, color: AppColors.appColor),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              if (shift.isDefault) _badge('Default', AppColors.appColor),
              _badge(
                shift.isActive ? 'Active' : 'Inactive',
                shift.isActive ? AppColors.appColor : AppColors.danger,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _info('Timing', timing),
          _info('Break', '${shift.breakMinutes}m'),
          _info(
            'Grace in / out',
            '${shift.graceInMinutes}m / ${shift.graceOutMinutes}m',
          ),
          _info(
            'Half / full day',
            '${shift.halfDayMinHours}h / ${shift.fullDayMinHours}h',
          ),
          _info('Assigned', '${shift.assignedCount}'),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: FontFamily.poppinsSemiBold,
        fontSize: 11,
        color: color,
      ),
    ),
  );

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6, right: 6),
    child: Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 12,
            color: AppColors.textGrey,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 12,
              color: Color(0xFF1F2A30),
            ),
          ),
        ),
      ],
    ),
  );
}

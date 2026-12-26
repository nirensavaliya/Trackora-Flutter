import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/company_holiday_model.dart';
import '../providers/company_holiday_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

const _fieldStyle = TextStyle(
  fontFamily: FontFamily.poppinsMedium,
  fontSize: 14,
  color: Color(0xFF1F2A30),
);

InputDecoration _fieldDecoration() => InputDecoration(
  isDense: true,
  filled: true,
  fillColor: const Color(0xFFF5F8F7),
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
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.danger),
  ),
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.danger),
  ),
);

class CompanyHolidayView extends StatefulWidget {
  const CompanyHolidayView({super.key});

  @override
  State<CompanyHolidayView> createState() => _CompanyHolidayViewState();
}

class _CompanyHolidayViewState extends State<CompanyHolidayView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CompanyHolidayProvider>()
        ..resetFilters()
        ..loadBranches()
        ..load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm([CompanyHoliday? holiday]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<CompanyHolidayProvider>()..initForm(holiday);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          HolidayFormDialog(provider: provider, isEdit: holiday != null),
    );
    if (saved == true) {
      _toast(holiday == null ? 'Holiday added' : 'Holiday updated');
    }
  }

  Future<void> _confirmDelete(CompanyHoliday holiday) async {
    final provider = context.read<CompanyHolidayProvider>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete holiday?',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 17,
            color: Color(0xFF1F2A30),
          ),
        ),
        content: Text(
          '"${holiday.name}" (${holiday.date}) will be deleted.',
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 14,
            color: Color(0xFF1F2A30),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                color: AppColors.textGrey,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
    if (yes != true) return;

    final error = await provider.delete(holiday);
    if (!mounted) return;
    _toast(error ?? 'Holiday deleted', isError: error != null);
  }

  void _toast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      backgroundColor: isError ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  OutlineInputBorder _searchBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CompanyHolidayProvider>();
    final items = provider.items;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(
        title: 'Holidays',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add holiday',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 14),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _filters(provider),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.appColor,
                  onRefresh: provider.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 90),
                    children: [
                      if (provider.error != null) ...[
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
                      ] else if (items.isEmpty && !provider.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(top: 60),
                          child: Text(
                            'No holidays found',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsMedium,
                              fontSize: 14,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ),
                      for (final holiday in items)
                        _HolidayCard(
                          holiday: holiday,
                          onEdit: () => _openForm(holiday),
                          onDelete: () => _confirmDelete(holiday),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _filters(CompanyHolidayProvider provider) {
    final now = DateTime.now().year;
    final years = {
      for (var y = now - 3; y <= now + 3; y++) y,
      provider.year,
    }.toList()..sort();

    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: provider.search,
            style: _fieldStyle,
            decoration: InputDecoration(
              hintText: 'Search holidays',
              hintStyle: const TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 14,
                color: AppColors.textGrey,
              ),
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: _searchBorder(
                AppColors.textGrey.withValues(alpha: 0.20),
              ),
              focusedBorder: _searchBorder(AppColors.appColor),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _box(
                  DropdownButton<int>(
                    value: provider.year,
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    style: _fieldStyle,
                    items: [
                      for (final y in years)
                        DropdownMenuItem(
                          value: y,
                          child: Text('$y', style: _fieldStyle),
                        ),
                    ],
                    onChanged: (y) {
                      if (y != null) provider.setYear(y);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _box(
                  DropdownButton<HolidayType>(
                    value: provider.type,
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    style: _fieldStyle,
                    items: [
                      for (final t in HolidayType.values)
                        DropdownMenuItem(
                          value: t,
                          child: Text(t.label, style: _fieldStyle),
                        ),
                    ],
                    onChanged: (t) {
                      if (t != null) provider.setType(t);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _box(
            DropdownButton<String?>(
              value: provider.filterBranchId,
              isExpanded: true,
              dropdownColor: Colors.white,
              style: _fieldStyle,
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All branches', style: _fieldStyle),
                ),
                for (final b in provider.branches)
                  DropdownMenuItem<String?>(
                    value: b.id,
                    child: Text(b.name, style: _fieldStyle),
                  ),
              ],
              onChanged: provider.setFilterBranch,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Optional holidays count only for employees who pick them '
            '(the yearly limit is in the Company tab).',
            style: TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 11,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(Widget dropdown) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.20)),
    ),
    child: DropdownButtonHideUnderline(child: dropdown),
  );
}

class _HolidayCard extends StatelessWidget {
  const _HolidayCard({
    required this.holiday,
    required this.onEdit,
    required this.onDelete,
  });

  final CompanyHoliday holiday;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(holiday.date);
    final color = holiday.isOptional
        ? Colors.orange.shade800
        : AppColors.appColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  date == null ? '-' : '${date.day}',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 17,
                    color: color,
                  ),
                ),
                Text(
                  date == null ? '' : _months[date.month - 1],
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsMedium,
                    fontSize: 11,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  holiday.name,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 14,
                    color: Color(0xFF1F2A30),
                  ),
                ),
                Text(
                  holiday.branchId == null
                      ? 'All branches'
                      : holiday.branchName ?? 'Branch',
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
                Text(
                  holiday.isOptional ? 'Optional' : 'Fixed',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 11,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: onEdit,
            icon: Icon(Icons.edit_outlined, color: AppColors.appColor),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class HolidayFormDialog extends StatefulWidget {
  const HolidayFormDialog({
    super.key,
    required this.provider,
    required this.isEdit,
  });

  final CompanyHolidayProvider provider;
  final bool isEdit;

  @override
  State<HolidayFormDialog> createState() => _HolidayFormDialogState();
}

class _HolidayFormDialogState extends State<HolidayFormDialog> {
  final _formKey = GlobalKey<FormState>();

  CompanyHolidayProvider get _p => widget.provider;

  Future<void> _pickDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _p.formDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) _p.setDate(picked);
  }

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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _p,
      builder: (context, _) => PopScope(
        canPop: !_p.isSaving,
        child: Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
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
                        widget.isEdit ? 'Edit holiday' : 'Add holiday',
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
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  child: Form(key: _formKey, child: _content()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final date = _p.formDate;
    final selected = _p.formBranchId;
    final missing =
        selected != null && !_p.branches.any((b) => b.id == selected);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Date'),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _p.isSaving ? null : _pickDate,
          child: InputDecorator(
            decoration: _fieldDecoration().copyWith(
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(
              date == null ? 'Select date' : _p.apiDate(date),
              style: TextStyle(
                fontFamily: date == null
                    ? FontFamily.poppinsRegular
                    : FontFamily.poppinsMedium,
                fontSize: 14,
                color: date == null
                    ? AppColors.textGrey
                    : const Color(0xFF1F2A30),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _label('Name'),
        TextFormField(
          controller: _p.nameController,
          readOnly: _p.isSaving,
          style: _fieldStyle,
          textCapitalization: TextCapitalization.words,
          decoration: _fieldDecoration().copyWith(
            hintText: 'Enter holiday name',
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Name is required' : null,
        ),
        const SizedBox(height: 12),
        _label('Branch'),
        InputDecorator(
          decoration: _fieldDecoration().copyWith(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 2,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: selected,
              isExpanded: true,
              dropdownColor: Colors.white,
              style: _fieldStyle,
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All branches', style: _fieldStyle),
                ),
                for (final b in _p.branches)
                  DropdownMenuItem<String?>(
                    value: b.id,
                    child: Text(b.name, style: _fieldStyle),
                  ),
                if (missing)
                  DropdownMenuItem<String?>(
                    value: selected,
                    child: Text(
                      _p.formBranchName ?? 'Selected branch',
                      style: _fieldStyle,
                    ),
                  ),
              ],
              onChanged: _p.isSaving ? null : _p.setFormBranch,
            ),
          ),
        ),
        CheckboxListTile(
          value: _p.isOptional,
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.appColor,
          title: const Text(
            'Optional (employees pick it)',
            style: TextStyle(
              fontFamily: FontFamily.poppinsMedium,
              fontSize: 13,
              color: Color(0xFF1F2A30),
            ),
          ),
          onChanged: _p.isSaving ? null : (v) => _p.setOptional(v ?? false),
        ),
        const SizedBox(height: 8),
        Row(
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.appColor.withValues(
                    alpha: 0.6,
                  ),
                  elevation: 0,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _p.isSaving ? null : _save,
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
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: FontFamily.poppinsSemiBold,
        fontSize: 12,
        color: Color(0xFF1F2A30),
      ),
    ),
  );
}

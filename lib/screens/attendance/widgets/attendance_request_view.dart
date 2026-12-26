// lib/screens/attendance/widgets/requests_view.dart

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/attendance_request_model.dart';

import '../Provider/attendace_request_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

TextStyle _text(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = AppColors.title,
}) => TextStyle(
  fontFamily: FontFamily.interFor(
    weight.value >= FontWeight.w700.value ? FontWeight.w600 : weight,
  ),
  fontSize: size,
  color: color,
);

OutlineInputBorder get _inputBorder => OutlineInputBorder(
  borderRadius: BorderRadius.circular(10),
  borderSide: const BorderSide(color: AppColors.border),
);

InputDecoration _decoration(String hint, {Widget? prefix, Widget? suffix}) =>
    InputDecoration(
      hintText: hint,
      prefixIcon: prefix,
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: _inputBorder,
      enabledBorder: _inputBorder,
    );

String _two(int n) => n.toString().padLeft(2, '0');

String _dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

Color _statusColor(String status) => switch (status) {
  'PENDING' => AppColors.changeBorder,
  'APPROVED' => AppColors.greenColor,
  'REJECTED' => AppColors.redColor,
  'CANCELLED' => AppColors.redColor,
  _ => AppColors.muted,
};

Color _statusBg(String status) => switch (status) {
  'PENDING' => AppColors.orangeShadesColor,
  'APPROVED' => AppColors.greenShadesColor,
  'REJECTED' => AppColors.redShadesColor,
  'CANCELLED' => AppColors.redShadesColor,
  _ => const Color(0xFFF3F4F6),
};

/// Same request dialog used by Apply. The form itself is unchanged.
Future<bool?> showAttendanceRequestDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (_) => const _RequestForm(),
  );
}

void _toast(String message, {bool error = false}) {
  Fluttertoast.showToast(
    msg: message,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
    backgroundColor: error ? Colors.red.shade700 : AppColors.appColor,
    textColor: Colors.white,
  );
}

class RequestsView extends StatefulWidget {
  const RequestsView({super.key});

  @override
  State<RequestsView> createState() => _RequestsViewState();
}

class _RequestsViewState extends State<RequestsView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = context.read<AttendanceRequestProvider>();
    _searchController.text = provider.search;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm() async {
    final sent = await showAttendanceRequestDialog(context);

    if (sent == true && mounted) {
      _toast('Request sent for approval');
    }
  }

  Future<void> _cancelRequest(AttendanceRequest request) async {
    final ok = await showAppConfirmDialog(
      context: context,
      title: 'Cancel request?',
      message: 'This pending attendance request will be cancelled.',
      cancelLabel: 'No',
      confirmLabel: 'Yes',
      confirmColor: const Color(0xFFD32F2F),
    );
    if (ok != true || !mounted) return;

    final error = await context.read<AttendanceRequestProvider>().cancel(
      request.id,
    );
    if (!mounted) return;
    _toast(error ?? 'Request cancelled', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AttendanceRequestProvider>();
    final items = p.items;

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: p.setSearch,
                      style: _text(13),
                      decoration: _decoration(
                        'Search reason',
                        prefix: const Icon(Icons.search, size: 18),
                        suffix: p.search.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: () {
                                  _searchController.clear();
                                  p.setSearch('');
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _openForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.appColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Apply'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.appColor,
                onRefresh: p.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  children: [
                    if (p.errorMessage != null)
                      Center(
                        child: Column(
                          children: [
                            Text(
                              p.errorMessage!,
                              style: _text(13, color: AppColors.muted),
                            ),
                            TextButton(
                              onPressed: p.load,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else if (items.isEmpty && !p.isLoading)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            'No requests found',
                            style: _text(13, color: AppColors.muted),
                          ),
                        ),
                      ),
                    for (final item in items) _card(item, p),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (p.isLoading) const AppLoaderOverlay(),
      ],
    );
  }

  Widget _card(AttendanceRequest r, AttendanceRequestProvider provider) {
    final color = _statusColor(r.status);
    final applied = r.createdAt == null
        ? '-'
        : _dateKey(r.createdAt!.toLocal());
    final pending = r.status == 'PENDING';
    final cancelling = provider.cancellingId == r.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.typeLabel,
                  style: _text(14, weight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusBg(r.status),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withValues(alpha: 0.22)),
                ),
                child: Text(
                  r.status,
                  style: _text(9, weight: FontWeight.w800, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${r.date}   ·   ${r.fromTime ?? '—'} – ${r.toTime ?? '—'}',
            style: _text(12, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(r.reason, style: _text(13)),
          if (r.decisionComment != null && r.decisionComment!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Decision: ${r.decisionComment}',
              style: _text(12, color: color),
            ),
          ],
          const Divider(height: 20, color: AppColors.border),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Applied $applied',
                  style: _text(11, color: AppColors.muted),
                ),
              ),
              if (pending)
                cancelling
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 1.8),
                      )
                    : OutlinedButton(
                        onPressed: () => _cancelRequest(r),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD32F2F),
                          side: const BorderSide(color: Color(0xFFF0C2C2)),
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: _text(
                            12,
                            weight: FontWeight.w700,
                            color: const Color(0xFFD32F2F),
                          ),
                        ),
                      ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequestForm extends StatefulWidget {
  const _RequestForm();

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  static const _types = {
    'REGULARIZATION': 'Regularization',
    'ON_DUTY': 'On duty',
    'WORK_FROM_HOME': 'Work from home',
    'OVERTIME': 'Overtime',
  };

  String _type = 'REGULARIZATION';
  bool get _isRegularization => _type == 'REGULARIZATION';
  DateTime _date = DateTime.now();
  TimeOfDay? _from;
  TimeOfDay? _to;
  String? _error;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String? _time(TimeOfDay? t) =>
      t == null ? null : '${_two(t.hour)}:${_two(t.minute)}';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool isIn) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isIn ? _from : _to) ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => isIn ? _from = picked : _to = picked);
  }

  Future<void> _submit() async {
    final reason = _reason.text.trim();
    String? error;
    if (_isRegularization && _from == null && _to == null) {
      error = 'Please select in time, out time, or both';
    } else if (reason.isEmpty) {
      error = 'Please enter a reason';
    }
    setState(() => _error = error);
    if (error != null) return;

    final provider = context.read<AttendanceRequestProvider>();
    final ok = await provider.submit(
      type: _type,
      date: _dateKey(_date),
      fromTime: _time(_from),
      toTime: _time(_to),
      reason: reason,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = provider.submitError);
    }
  }

  Widget _field(String label, String value, IconData icon, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _text(12, weight: FontWeight.w700)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          child: InputDecorator(
            decoration: _decoration('', suffix: Icon(icon, size: 18)),
            child: Text(value, style: _text(13)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sending = context.watch<AttendanceRequestProvider>().isSubmitting;

    return AppDialogShell(
      title: 'Attendance request',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Type', style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _type,
            isExpanded: true,
            decoration: _decoration(''),
            items: [
              for (final t in _types.entries)
                DropdownMenuItem(value: t.key, child: Text(t.value)),
            ],
            onChanged: sending
                ? null
                : (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: 14),
          _field(
            'Date',
            '${_two(_date.day)}/${_two(_date.month)}/${_date.year}',
            Icons.calendar_today_outlined,
            _pickDate,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _field(
                  _isRegularization
                      ? 'Correct in time (IST)'
                      : 'From time (IST)',
                  _from?.format(context) ?? '--:--',
                  Icons.access_time,
                  () => _pickTime(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _field(
                  _isRegularization
                      ? 'Correct out time (IST)'
                      : 'To time (IST)',
                  _to?.format(context) ?? '--:--',
                  Icons.access_time,
                  () => _pickTime(false),
                ),
              ),
            ],
          ),
          if (_isRegularization) ...[
            const SizedBox(height: 8),
            Text(
              'Give the in time, the out time, or both. '
              'After approval the day counts as present.',
              style: _text(12, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 14),
          Text('Reason', style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: _reason,
            maxLines: 3,
            enabled: !sending,
            style: _text(13),
            decoration: _decoration('Write reason'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: _text(12, color: const Color(0xFFDC2626))),
          ],
          const SizedBox(height: 18),
          AppDialogActions(
            cancelLabel: 'Cancel',
            primaryLabel: 'Send for approval',
            busy: sending,
            onPrimary: _submit,
          ),
        ],
      ),
    );
  }
}

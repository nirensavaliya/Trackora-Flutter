import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/screens/attendance/Provider/attendace_request_provider.dart';

Future<bool?> showOvertimeRequestDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (_) => const _OvertimeRequestForm(),
  );
}

class _OvertimeRequestForm extends StatefulWidget {
  const _OvertimeRequestForm();

  @override
  State<_OvertimeRequestForm> createState() => _OvertimeRequestFormState();
}

class _OvertimeRequestFormState extends State<_OvertimeRequestForm> {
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

  String _two(int n) => n.toString().padLeft(2, '0');

  String _dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  String? _time(TimeOfDay? t) =>
      t == null ? null : '${_two(t.hour)}:${_two(t.minute)}';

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

  Future<void> _pickTime(bool isFrom) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isFrom ? _from : _to) ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => isFrom ? _from = picked : _to = picked);
  }

  Future<void> _submit() async {
    final reason = _reason.text.trim();
    String? error;
    if (_from == null || _to == null) {
      error = 'Please select OT from and OT to time';
    } else if (reason.isEmpty) {
      error = 'Please enter a reason';
    }
    setState(() => _error = error);
    if (error != null) return;

    final provider = context.read<AttendanceRequestProvider>();
    final ok = await provider.submit(
      type: 'OVERTIME',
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
            decoration: appDialogFieldDecoration().copyWith(
              suffixIcon: Icon(icon, size: 18),
            ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Type', style: _text(12, weight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    InputDecorator(
                      decoration: appDialogFieldDecoration(),
                      child: Text('Overtime', style: _text(13)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _field(
                  'Date',
                  '${_two(_date.day)}/${_two(_date.month)}/${_date.year}',
                  Icons.calendar_today_outlined,
                  sending ? () {} : _pickDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _field(
                  'OT from (IST)',
                  _from == null ? '--:-- --' : _time(_from)!,
                  Icons.access_time,
                  sending ? () {} : () => _pickTime(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _field(
                  'OT to (IST)',
                  _to == null ? '--:-- --' : _time(_to)!,
                  Icons.access_time,
                  sending ? () {} : () => _pickTime(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Reason', style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: _reason,
            maxLines: 3,
            enabled: !sending,
            style: _text(13),
            decoration: appDialogFieldDecoration(),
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

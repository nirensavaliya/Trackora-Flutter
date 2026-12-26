import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/data/models/attendance_calendar_model.dart';
import 'package:trackora/screens/attendance/Provider/attendance_calendar_provider.dart';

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

String istClock(DateTime? value) {
  if (value == null) return '';
  final ist = value.toUtc().add(const Duration(hours: 5, minutes: 30));
  final hour = ist.hour.toString().padLeft(2, '0');
  final minute = ist.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String workedLabel(int minutes) {
  if (minutes <= 0) return '0m';
  final hours = minutes ~/ 60;
  final mins = minutes % 60;
  if (hours == 0) return '${mins}m';
  if (mins == 0) return '${hours}h';
  return '${hours}h ${mins}m';
}

String statusText(String status) {
  const labels = {
    'PRESENT': 'Present',
    'LATE': 'Present (late)',
    'ABSENT': 'Absent',
    'ON_LEAVE': 'Leave',
    'HALF_DAY': 'Half day',
    'WEEKLY_OFF': 'Weekly off',
    'HOLIDAY': 'Holiday',
    'ON_DUTY': 'On duty',
    'WFH': 'Work from home',
    'MISSED_PUNCH': 'Missed punch',
  };
  if (status.isEmpty) return 'Not yet';
  return labels[status] ?? status;
}

Future<void> showAttendanceDayDialog({
  required BuildContext context,
  required AttendanceCalendarDay day,
  required bool canEdit,
  required bool canRequest,
  required String? employeeId,
  required VoidCallback onRequest,
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (_) => _DayDetailDialog(
      day: day,
      canEdit: canEdit,
      canRequest: canRequest,
      employeeId: employeeId,
      onRequest: onRequest,
    ),
  );
}

class _DayDetailDialog extends StatelessWidget {
  const _DayDetailDialog({
    required this.day,
    required this.canEdit,
    required this.canRequest,
    required this.employeeId,
    required this.onRequest,
  });

  final AttendanceCalendarDay day;
  final bool canEdit;
  final bool canRequest;
  final String? employeeId;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final shift = day.shift;
    final inOut = day.checkInAt == null
        ? '—'
        : '${istClock(day.checkInAt)} – ${day.checkOutAt == null ? 'not punched out' : istClock(day.checkOutAt)}';

    return AppDialogShell(
      title: day.date,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Status', statusText(day.status), badge: day.code),
          _row(
            'Shift',
            shift == null
                ? '—'
                : '${shift.name} (${shift.startTime}–${shift.endTime}${shift.isNightShift ? ', night' : ''})',
          ),
          _row('In / out', inOut),
          _row('Worked', workedLabel(day.workedMinutes)),
          _row(
            'Late / early',
            '${day.lateByMinutes}m late · ${day.earlyByMinutes}m early'
                '${day.latePenaltyApplied ? ' · late-mark penalty applied' : ''}',
          ),
          _row('Overtime', workedLabel(day.overtimeMinutes)),
          if (day.holidayName != null) _row('Holiday', day.holidayName!),
          if (day.leaveType != null) _row('Leave', day.leaveType!),
          if (day.remarks != null && day.remarks!.isNotEmpty)
            _row('Remarks', day.remarks!),
          if (day.requests.isNotEmpty)
            _row(
              'Requests',
              day.requests
                  .map((item) => '${item.type} ${item.status}')
                  .join('\n'),
            ),
          if (day.locked) ...[
            const SizedBox(height: 8),
            Text(
              'This month is locked.',
              style: _text(12, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.appColor,
                  side: const BorderSide(color: AppColors.border),
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Close'),
              ),
              if (canRequest)
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onRequest();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Request regularization / on duty'),
                ),
              if (canEdit)
                ElevatedButton(
                  onPressed: () async {
                    final saved = await showDialog<bool>(
                      context: context,
                      useRootNavigator: true,
                      builder: (_) =>
                          _CorrectDayDialog(day: day, employeeId: employeeId),
                    );
                    if (saved == true && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Correct this day'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {String? badge}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: _text(12, color: AppColors.muted)),
          ),
          Expanded(
            child: Row(
              children: [
                if (badge != null && badge.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEC),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badge,
                      style: _text(10, weight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(value, style: _text(13, weight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CorrectDayDialog extends StatefulWidget {
  const _CorrectDayDialog({required this.day, required this.employeeId});

  final AttendanceCalendarDay day;
  final String? employeeId;

  @override
  State<_CorrectDayDialog> createState() => _CorrectDayDialogState();
}

class _CorrectDayDialogState extends State<_CorrectDayDialog> {
  static const _statuses = {
    '': 'Calculate',
    'PRESENT': 'Present',
    'ABSENT': 'Absent',
    'ON_LEAVE': 'Leave',
    'HALF_DAY': 'Half day',
    'WEEKLY_OFF': 'Weekly off',
    'HOLIDAY': 'Holiday',
    'ON_DUTY': 'On duty',
    'WFH': 'Work from home',
    'MISSED_PUNCH': 'Missed punch',
  };

  late TimeOfDay? _in = _parse(istClock(widget.day.checkInAt));
  late TimeOfDay? _out = _parse(istClock(widget.day.checkOutAt));
  String _status = '';
  late final _remarks = TextEditingController(text: widget.day.remarks ?? '');
  final _reason = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _remarks.dispose();
    _reason.dispose();
    super.dispose();
  }

  TimeOfDay? _parse(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String? _time(TimeOfDay? value) {
    if (value == null) return null;
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _pick(bool isIn) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isIn ? _in : _out) ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => isIn ? _in = picked : _out = picked);
  }

  Future<void> _save() async {
    final reason = _reason.text.trim();
    if (reason.length < 3) {
      setState(() => _error = 'Reason must be at least 3 characters');
      return;
    }
    final employeeId = widget.employeeId;
    if ((widget.day.attendanceId == null || widget.day.attendanceId!.isEmpty) &&
        (employeeId == null || employeeId.isEmpty)) {
      setState(() => _error = 'Employee not found');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await context.read<AttendanceCalendarProvider>().correctDay(
      day: widget.day,
      employeeId: employeeId ?? '',
      checkIn: _time(_in),
      checkOut: _time(_out),
      status: _status,
      remarks: _remarks.text.trim(),
      reason: reason,
    );
    if (!mounted) return;
    if (error == null) {
      final reloadError = context
          .read<AttendanceCalendarProvider>()
          .errorMessage;
      Fluttertoast.showToast(
        msg: reloadError ?? 'Attendance updated',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: reloadError != null
            ? Colors.red.shade700
            : AppColors.appColor,
        textColor: Colors.white,
      );
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  Widget _timeField(String label, TimeOfDay? value, VoidCallback onTap) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(12, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          InkWell(
            onTap: _saving ? null : onTap,
            child: InputDecorator(
              decoration: appDialogFieldDecoration().copyWith(
                suffixIcon: const Icon(Icons.access_time, size: 18),
              ),
              child: Text(
                value == null ? '--:-- --' : _time(value)!,
                style: _text(13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'Correct ${widget.day.date}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _timeField('In (IST)', _in, () => _pick(true)),
              const SizedBox(width: 10),
              _timeField('Out (IST)', _out, () => _pick(false)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Force status (leave empty to calculate from punches)',
            style: _text(12, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _status,
            isExpanded: true,
            decoration: appDialogFieldDecoration(),
            items: [
              for (final entry in _statuses.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() => _status = value ?? ''),
          ),
          const SizedBox(height: 12),
          Text('Remarks', style: _text(12, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _remarks,
            enabled: !_saving,
            style: _text(13),
            decoration: appDialogFieldDecoration(),
          ),
          const SizedBox(height: 12),
          Text(
            'Reason for the change (saved in the audit log)',
            style: _text(12, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _reason,
            enabled: !_saving,
            style: _text(13),
            decoration: appDialogFieldDecoration(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: _text(12, color: const Color(0xFFDC2626))),
          ],
          const SizedBox(height: 16),
          AppDialogActions(
            cancelLabel: 'Cancel',
            primaryLabel: 'Save',
            busy: _saving,
            onPrimary: _save,
          ),
        ],
      ),
    );
  }
}

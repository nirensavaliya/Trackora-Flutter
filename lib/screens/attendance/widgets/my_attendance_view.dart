import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/attendance_calendar_model.dart';
import 'package:trackora/screens/attendance/Provider/attendance_calendar_provider.dart';
import 'package:trackora/screens/attendance/Provider/attendance_provider.dart';
import 'package:trackora/screens/attendance/Provider/attendace_request_provider.dart';
import 'package:trackora/screens/attendance/widgets/attendance_day_dialogs.dart';
import 'package:trackora/screens/attendance/widgets/attendance_punch_card.dart';
import 'package:trackora/screens/attendance/widgets/attendance_request_view.dart';
import 'package:trackora/screens/attendance/widgets/overtime_requests_pane.dart';
import 'package:trackora/screens/home/providers/home_provider.dart';

class MyAttendanceView extends StatefulWidget {
  const MyAttendanceView({super.key});

  @override
  State<MyAttendanceView> createState() => _MyAttendanceViewState();
}

class _MyAttendanceViewState extends State<MyAttendanceView> {
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _tabs = [
    'List view',
    'Calendar view',
    'Overtime requests',
    'Attendance requests',
  ];

  bool _hours = false;
  int _tab = 0;
  DateTime _selected = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AttendanceCalendarProvider>().load();
      final home = context.read<HomeProvider>();
      if (home.showPunchCard) home.loadTodayAttendance();
    });
  }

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

  String _two(int n) => n.toString().padLeft(2, '0');

  String _dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  String _headerDate(DateTime d) =>
      '${d.day} ${_shortMonths[d.month - 1]} ${d.year}';

  String _clock(DateTime? value) {
    if (value == null) return '—';
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = _two(local.minute);
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _minutes(int minutes, {bool zeroAsDash = true}) {
    if (minutes <= 0) return zeroAsDash ? '—' : '0 hrs';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours == 0) return '$mins mins';
    if (mins == 0) return '$hours hrs';
    return '$hours hrs $mins mins';
  }

  String _otHours(num hours) {
    if (hours == hours.roundToDouble()) return '${hours.toInt()} hrs';
    return '$hours hrs';
  }

  Future<void> _reload() async {
    final home = context.read<HomeProvider>();
    await Future.wait([
      context.read<AttendanceCalendarProvider>().load(),
      if (home.showPunchCard) home.loadTodayAttendance(),
    ]);
  }

  Future<void> _apply() async {
    final sent = await showAttendanceRequestDialog(context);
    if (sent != true || !mounted) return;
    Fluttertoast.showToast(msg: 'Request sent for approval');
    await Future.wait([
      _reload(),
      context.read<AttendanceRequestProvider>().load(),
    ]);
  }

  Future<void> _pickMonth() async {
    final provider = context.read<AttendanceCalendarProvider>();
    var year = provider.year;
    var month = provider.month;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialog) {
            return AlertDialog(
              title: Text(
                'Select month',
                style: _text(16, weight: FontWeight.w700),
              ),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => setDialog(() => year--),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            '$year',
                            textAlign: TextAlign.center,
                            style: _text(15, weight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setDialog(() => year++),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      childAspectRatio: 2.2,
                      children: [
                        for (var i = 1; i <= 12; i++)
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(context, DateTime(year, i)),
                            child: Text(
                              _shortMonths[i - 1],
                              style: _text(
                                13,
                                weight: i == month
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: i == month
                                    ? AppColors.appColor
                                    : AppColors.title,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (picked == null || !mounted) return;
    final now = DateTime.now();
    final nextSelected = picked.year == now.year && picked.month == now.month
        ? DateTime(now.year, now.month, now.day)
        : DateTime(picked.year, picked.month, 1);
    setState(() => _selected = nextSelected);
    await provider.load(year: picked.year, month: picked.month);
  }

  List<AttendanceCalendarDay> _visibleDays(AttendanceCalendarData data) {
    final today = DateTime.now();
    final todayKey = _dateKey(today);
    final inCurrentMonth = data.year == today.year && data.month == today.month;
    final days = data.days.where((day) {
      if (!inCurrentMonth) return true;
      return day.date.compareTo(todayKey) <= 0;
    }).toList();
    return days.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceCalendarProvider>();
    final home = context.watch<HomeProvider>();
    final data = provider.calendar;
    final selectedDay = data?.dayOn(_dateKey(_selected));
    final showSummary = _tab <= 1;

    return Stack(
      children: [
        NestedScrollView(

          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  children: [
                    if (home.showPunchCard) ...[
                      AttendancePunchSection(home: home),
                      const SizedBox(height: 18),
                    ],
                    _toolbar(provider, selectedDay),
                    if (showSummary && data != null) ...[
                      const SizedBox(height: 12),
                      _summary(data),
                    ],
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: _tabBar(),
              ),
            ),
          ],
          body: _body(provider),
        ),
        if (provider.isLoading) const AppLoaderOverlay(),
      ],
    );
  }

  Widget _toolbar(
    AttendanceCalendarProvider provider,
    AttendanceCalendarDay? selectedDay,
  ) {
    final shift = selectedDay?.shift?.headerLabel ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _modeChip('Day', !_hours, () => setState(() => _hours = false)),
            const SizedBox(width: 14),
            _modeChip('Hours', _hours, () => setState(() => _hours = true)),
            const SizedBox(width: 8),
            Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: _pickMonth,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '${_months[provider.month - 1]} ${provider.year}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _text(13, weight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                          color: AppColors.appColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _headerDate(_selected),
                  style: _text(16, weight: FontWeight.w800),
                ),
                if (shift.isNotEmpty)
                  Text(shift, style: _text(11, color: AppColors.muted)),
              ],
            ),
            OutlinedButton.icon(
              onPressed: _apply,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.title,
                side: const BorderSide(color: AppColors.border),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: Text(
                'Apply partial day',
                style: _text(
                  12,
                  weight: FontWeight.w700,
                  color: AppColors.appColor,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _modeChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Text(
            label,
            style: _text(
              14,
              weight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.appColor : AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 2,
            width: 28,
            color: selected ? AppColors.appColor : Colors.transparent,
          ),
        ],
      ),
    );
  }

  Widget _summary(AttendanceCalendarData data) {
    final totals = data.totals;
    final worked = data.days.fold<int>(
      0,
      (sum, day) => sum + day.workedMinutes,
    );
    final lateBy = data.days.fold<int>(
      0,
      (sum, day) => sum + day.lateByMinutes,
    );
    final cards = _hours
        ? [
            _Stat(
              'Net hours',
              _minutes(worked),
              const Color(0xFFE7F7F1),
              const Color(0xFF16A37F),
            ),
            _Stat(
              'Late by',
              _minutes(lateBy),
              const Color(0xFFFDECEC),
              const Color(0xFFEF4462),
            ),
            _Stat(
              'Overtime',
              _otHours(totals.otHours),
              const Color(0xFFFFF4E8),
              const Color(0xFFF08A24),
            ),
            _Stat(
              'Late marks',
              '${totals.lateCount}',
              const Color(0xFFEAF2FE),
              const Color(0xFF3B82F6),
            ),
          ]
        : [
            _Stat(
              'Present',
              '${totals.present} Days',
              const Color(0xFFE7F7F1),
              const Color(0xFF16A37F),
            ),
            _Stat(
              'Absent',
              '${totals.absent} Days',
              const Color(0xFFFDECEC),
              const Color(0xFFEF4462),
            ),
            _Stat(
              'Weekly off',
              '${totals.weeklyOffs} Days',
              const Color(0xFFFFF4E8),
              const Color(0xFFF08A24),
            ),
            _Stat(
              'Holiday',
              '${totals.holidays} Days',
              const Color(0xFFEAF2FE),
              const Color(0xFF3B82F6),
            ),
            _Stat(
              'Paid leave',
              '${_count(totals.paidLeave)} Days',
              const Color(0xFFF3EEFF),
              const Color(0xFF8B5CF6),
            ),
            _Stat(
              'Unpaid leave',
              '${_count(totals.unpaidLeave)} Days',
              const Color(0xFFEAF2FE),
              const Color(0xFF3B82F6),
            ),
            _Stat(
              'Penalty',
              '${_count(totals.penaltyDays)} Days',
              const Color(0xFFFDECEC),
              const Color(0xFFEF4462),
            ),
            _Stat(
              'Overtime',
              '${_count(totals.otHours)} Hrs',
              const Color(0xFFFFF4E8),
              const Color(0xFFF08A24),
            ),
          ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cards.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 78,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        final card = cards[index];
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: card.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: card.color.withValues(alpha: 0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      card.label,
                      style: _text(
                        12,
                        weight: FontWeight.w600,
                        color: card.color,
                      ),
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: card.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(card.value, style: _text(18, weight: FontWeight.w800)),
            ],
          ),
        );
      },
    );
  }

  String _count(num value) {
    if (value == value.roundToDouble()) return '${value.toInt()}';
    return '$value';
  }

  Widget _tabBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    Text(
                      _tabs[i],
                      style: _text(
                        13,
                        weight: _tab == i ? FontWeight.w700 : FontWeight.w500,
                        color: _tab == i ? AppColors.appColor : AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 2,
                      width: 36,
                      color: _tab == i
                          ? AppColors.appColor
                          : Colors.transparent,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _body(AttendanceCalendarProvider provider) {
    if (_tab == 2) return const OvertimeRequestsPane();
    if (_tab == 3) return const RequestsView();

    if (provider.errorMessage != null && provider.calendar == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              provider.errorMessage!,
              style: _text(13, color: AppColors.muted),
            ),
            TextButton(onPressed: _reload, child: const Text('Retry')),
          ],
        ),
      );
    }

    final data = provider.calendar;
    if (data == null) return const SizedBox.shrink();

    final refreshError = provider.errorMessage;

    if (_tab == 1) {
      return RefreshIndicator(
        color: AppColors.appColor,
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            if (refreshError != null) ...[
              _refreshError(refreshError),
              const SizedBox(height: 8),
            ],
            _legend(compact: true),
            const SizedBox(height: 10),
            _calendar(data),
            const SizedBox(height: 12),
            _selectedDayCard(data.dayOn(_dateKey(_selected))),
            const SizedBox(height: 12),
            _legend(compact: false),
            const SizedBox(height: 16),
            _optionalHolidays(provider.optionalHolidays),
          ],
        ),
      );
    }

    final days = _visibleDays(data);
    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
        children: [
          if (refreshError != null) ...[
            _refreshError(refreshError),
            const SizedBox(height: 8),
          ],
          if (!_hours) ...[_legend(compact: true), const SizedBox(height: 8)],
          if (_hours) _tableHeader(),
          if (days.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No attendance found',
                  style: _text(13, color: AppColors.muted),
                ),
              ),
            ),
          for (final day in days) _hours ? _hoursRow(day) : _dayRow(day),
          const SizedBox(height: 16),
          _optionalHolidays(provider.optionalHolidays),
        ],
      ),
    );
  }

  Widget _legend({required bool compact}) {
    final items = compact
        ? const [
            ('P', 'Present', Color(0xFF16A37F), Color(0xFFE7F7F1)),
            ('A', 'Absent', Color(0xFFEF4462), Color(0xFFFDECEC)),
            ('L', 'Leave', Color(0xFF3B82F6), Color(0xFFEAF2FE)),
            ('WO', 'Weekly off', Color(0xFF64748B), Color(0xFFEEF1F4)),
            ('H', 'Holiday', Color(0xFF8B5CF6), Color(0xFFF3EEFF)),
            ('P', 'Late mark', Color(0xFFF08A24), Color(0xFFFFF4E8)),
          ]
        : const [
            ('P', 'Present', Color(0xFF16A37F), Color(0xFFE7F7F1)),
            ('A', 'Absent', Color(0xFFEF4462), Color(0xFFFDECEC)),
            ('HD', 'Half day', Color(0xFFD97706), Color(0xFFFFF4E0)),
            ('L', 'Leave', Color(0xFF3B82F6), Color(0xFFEAF2FE)),
            ('WO', 'Weekly off', Color(0xFF64748B), Color(0xFFEEF1F4)),
            ('H', 'Holiday', Color(0xFF8B5CF6), Color(0xFFF3EEFF)),
            ('OD', 'On duty', Color(0xFF0F766E), Color(0xFFE7F7F1)),
            ('WFH', 'Work from home', Color(0xFF2563EB), Color(0xFFEAF2FE)),
            ('MP', 'Missed punch', Color(0xFFD97706), Color(0xFFFFF4E0)),
            ('P', 'Late mark', Color(0xFFF08A24), Color(0xFFFFF4E8)),
            ('P', 'Edited / regularized', Color(0xFF16A37F), Color(0xFFE7F7F1)),
          ];

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _badge(
                item.$1,
                item.$3,
                item.$4,
                lateMark: item.$2 == 'Late mark',
                edited: item.$2 == 'Edited / regularized',
              ),
              const SizedBox(width: 4),
              Text(item.$2, style: _text(11, color: AppColors.muted)),
            ],
          ),
      ],
    );
  }

  Widget _refreshError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(message, style: _text(12, color: const Color(0xFFDC2626))),
    );
  }

  Widget _badge(
    String code,
    Color color,
    Color bg, {
    bool lateMark = false,
    bool edited = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: lateMark
              ? const Color(0xFFF08A24)
              : color.withValues(alpha: 0.35),
          width: lateMark || edited ? 1.4 : 1,
        ),
      ),
      foregroundDecoration: edited
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color, width: 1),
            )
          : null,
      child: Text(
        code.isEmpty ? '·' : code,
        style: _text(10, weight: FontWeight.w800, color: color),
      ),
    );
  }

  ({Color color, Color bg}) _tone(AttendanceCalendarDay day) {
    if (day.isLateMark) {
      return (color: const Color(0xFFF08A24), bg: const Color(0xFFFFF4E8));
    }
    switch (day.code) {
      case 'P':
      case 'OD':
      case 'WFH':
        return (color: const Color(0xFF16A37F), bg: const Color(0xFFE7F7F1));
      case 'A':
      case 'MP':
        return (color: const Color(0xFFEF4462), bg: const Color(0xFFFDECEC));
      case 'L':
      case 'HD':
        return (color: const Color(0xFF3B82F6), bg: const Color(0xFFEAF2FE));
      case 'H':
        return (color: const Color(0xFF8B5CF6), bg: const Color(0xFFF3EEFF));
      case 'WO':
        return (color: const Color(0xFF64748B), bg: const Color(0xFFEEF1F4));
      default:
        return (color: const Color(0xFF9CA3AF), bg: const Color(0xFFF3F4F6));
    }
  }

  Widget _tableHeader() {
    final labels = _hours
        ? const [
            'Date',
            'Shift',
            'In',
            'Out',
            'Net hours',
            'Late by',
            'Left early by',
            'Overtime',
          ]
        : const ['Date', 'Shift', 'Attendance log', 'Hours', 'Status'];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final label in labels)
              SizedBox(
                width: _hours ? 92 : (label == 'Attendance log' ? 150 : 88),
                child: Text(
                  label,
                  style: _text(
                    11,
                    weight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDay(AttendanceCalendarDay day) async {
    final date = day.dateValue;
    if (date != null) setState(() => _selected = date);
    final role = context.read<AttendanceProvider>().userRole;
    final today = _dateKey(DateTime.now());
    await showAttendanceDayDialog(
      context: context,
      day: day,
      canEdit: (role == 'HR' || role == 'ADMIN') && !day.locked,
      canRequest: !day.locked && day.date.compareTo(today) <= 0,
      employeeId: context
          .read<AttendanceCalendarProvider>()
          .calendar
          ?.employeeId,
      onRequest: () async {
        final sent = await showAttendanceRequestDialog(context);
        if (sent == true && mounted) {
          Fluttertoast.showToast(msg: 'Request sent for approval');
          await _reload();
        }
      },
    );
  }

  Widget _dayRow(AttendanceCalendarDay day) {
    final date = day.dateValue;
    final tone = _tone(day);
    final selected = day.date == _dateKey(_selected);
    return InkWell(
      onTap: () => _openDay(day),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.appColor : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 62,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        date == null
                            ? day.date
                            : '${date.day} ${_shortMonths[date.month - 1]}',
                        style: _text(13, weight: FontWeight.w600),
                      ),
                      Text(
                        date == null
                            ? ''
                            : _weekdays[date.weekday - 1].substring(0, 3),
                        style: _text(11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day.shift?.name ?? '—',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(13, weight: FontWeight.w600),
                      ),
                      Text(
                        day.shift == null
                            ? '—'
                            : '${day.shift!.startTime} – ${day.shift!.endTime}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _badge(
                  day.code,
                  tone.color,
                  tone.bg,
                  lateMark: day.isLateMark,
                  edited: day.isManuallyEdited,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _AnimatedAttendanceLog(
                    key: ValueKey(
                      '${day.date}-${day.logLabel}-${day.workedMinutes}-${day.checkInAt}-${day.checkOutAt}-${day.isLateMark}-${day.lateByMinutes}',
                    ),
                    day: day,
                    tone: tone,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _minutes(day.workedMinutes),
                  style: _text(11, color: AppColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _hoursRow(AttendanceCalendarDay day) {
    final selected = day.date == _dateKey(_selected);
    final date = day.dateValue;
    String inValue = _clock(day.checkInAt);
    if (day.checkInAt == null) {
      if (day.holidayName != null) {
        inValue = day.holidayName!;
      } else if (day.isWeeklyOff || day.code == 'WO') {
        inValue = 'Weekly off';
      }
    }
    return GestureDetector(
      onTap: () {
        if (date != null) setState(() => _selected = date);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.appColor : AppColors.border,
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _cell(day.date, 92, bold: true),
              _cell(day.shift?.code ?? '—', 92),
              _cell(inValue, 92),
              _cell(_clock(day.checkOutAt), 92),
              _cell(_minutes(day.workedMinutes), 92),
              _cell(_minutes(day.lateByMinutes), 92),
              _cell(_minutes(day.earlyByMinutes), 92),
              _cell(_minutes(day.overtimeMinutes), 92),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(String value, double width, {bool bold = false}) {
    return SizedBox(
      width: width,
      child: Text(
        value,
        style: _text(12, weight: bold ? FontWeight.w700 : FontWeight.w500),
      ),
    );
  }

  Widget _calendar(AttendanceCalendarData data) {
    final first = DateTime(data.year, data.month, 1);
    final daysInMonth = DateTime(data.year, data.month + 1, 0).day;
    final leading = first.weekday - 1;
    final todayKey = _dateKey(DateTime.now());
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              for (final label in const [
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
                'Sun',
              ])
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: _text(
                        11,
                        weight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var row = 0; row < rows; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: _calendarCell(
                        data,
                        row * 7 + col - leading + 1,
                        daysInMonth,
                        todayKey,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _calendarCell(
    AttendanceCalendarData data,
    int dayNumber,
    int daysInMonth,
    String todayKey,
  ) {
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 62);
    }
    final date = DateTime(data.year, data.month, dayNumber);
    final key = _dateKey(date);
    final day = data.dayOn(key);
    final selected = key == _dateKey(_selected);
    final isToday = key == todayKey;
    final tone = day == null
        ? (color: const Color(0xFF9CA3AF), bg: const Color(0xFFF3F4F6))
        : _tone(day);
    final upcoming =
        date.isAfter(DateTime.now()) &&
        (day == null || (day.code.isEmpty && day.checkInAt == null));
    final showBadge = day != null && day.code.isNotEmpty && !upcoming;

    return GestureDetector(
      onTap: () => setState(() => _selected = date),
      child: Container(
        height: 62,
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 4),
        decoration: BoxDecoration(
          color: showBadge ? tone.bg : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isToday || selected ? AppColors.appColor : AppColors.border,
            width: isToday || selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$dayNumber',
              maxLines: 1,
              style: _text(
                12,
                weight: FontWeight.w800,
                color: showBadge ? tone.color : AppColors.title,
              ),
            ),
            const Spacer(),
            if (showBadge)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  day.code,
                  maxLines: 1,
                  style: _text(10, weight: FontWeight.w800, color: tone.color),
                ),
              )
            else
              Text('·', style: _text(12, color: AppColors.muted)),
            const Spacer(),
            Text(
              day?.shift?.code ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: _text(8, weight: FontWeight.w600, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectedDayCard(AttendanceCalendarDay? day) {
    final tone = day == null
        ? (color: AppColors.muted, bg: const Color(0xFFF3F4F6))
        : _tone(day);
    final title = day == null
        ? 'No attendance for this date'
        : (day.holidayName ?? day.logLabel);
    return Container(
      width: double.infinity,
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
                  _headerDate(_selected),
                  style: _text(15, weight: FontWeight.w800),
                ),
              ),
              if (day != null && day.code.isNotEmpty)
                _badge(
                  day.code,
                  tone.color,
                  tone.bg,
                  lateMark: day.isLateMark,
                  edited: day.isManuallyEdited,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: _text(13, weight: FontWeight.w600, color: tone.color),
          ),
          if (day?.shift != null) ...[
            const SizedBox(height: 4),
            Text(
              '${day!.shift!.name} · ${day.shift!.startTime} – ${day.shift!.endTime}',
              style: _text(12, color: AppColors.muted),
            ),
          ],
          if (day != null) ...[
            const SizedBox(height: 8),
            Text(
              'In ${_clock(day.checkInAt)}   ·   Out ${_clock(day.checkOutAt)}   ·   ${_minutes(day.workedMinutes)}',
              style: _text(12, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _optionalHolidays(OptionalHolidayMine? data) {
    if (data == null || data.holidays.isEmpty) return const SizedBox.shrink();
    final today = _dateKey(DateTime.now());
    final busyId = context.watch<AttendanceCalendarProvider>().holidayActionId;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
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
              Expanded(
                child: Text(
                  'Optional holidays ${data.year}',
                  style: _text(15, weight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: data.used >= data.limit
                      ? const Color(0xFFFFF4E8)
                      : AppColors.mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${data.used} of ${data.limit} picked',
                  style: _text(
                    11,
                    weight: FontWeight.w700,
                    color: data.used >= data.limit
                        ? const Color(0xFFF08A24)
                        : AppColors.appColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Date',
                  style: _text(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Holiday',
                  style: _text(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(width: 64),
            ],
          ),
          const Divider(color: AppColors.border),
          for (final holiday in data.holidays)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      holiday.date,
                      style: _text(12, weight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      holiday.selected
                          ? '${holiday.name} · Picked'
                          : holiday.name,
                      style: _text(12),
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: holiday.date.compareTo(today) < 0
                        ? Text(
                            'Past',
                            textAlign: TextAlign.right,
                            style: _text(11, color: AppColors.muted),
                          )
                        : busyId == holiday.id
                        ? const Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                              ),
                            ),
                          )
                        : TextButton(
                            onPressed:
                                busyId != null ||
                                    (!holiday.selected &&
                                        data.used >= data.limit)
                                ? null
                                : () => _toggleHoliday(holiday),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 32),
                              foregroundColor: AppColors.appColor,
                            ),
                            child: Text(holiday.selected ? 'Drop' : 'Pick'),
                          ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _toggleHoliday(OptionalHoliday holiday) async {
    final error = await context
        .read<AttendanceCalendarProvider>()
        .toggleOptionalHoliday(holiday);
    if (!mounted || error == null) return;
    Fluttertoast.showToast(msg: error);
  }
}

class _Stat {
  const _Stat(this.label, this.value, this.bg, this.color);
  final String label;
  final String value;
  final Color bg;
  final Color color;
}

class _AnimatedAttendanceLog extends StatefulWidget {
  const _AnimatedAttendanceLog({
    super.key,
    required this.day,
    required this.tone,
  });

  final AttendanceCalendarDay day;
  final ({Color color, Color bg}) tone;

  @override
  State<_AnimatedAttendanceLog> createState() => _AnimatedAttendanceLogState();
}

class _AnimatedAttendanceLogState extends State<_AnimatedAttendanceLog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..forward();

  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _AnimatedAttendanceLog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.day.checkInAt != widget.day.checkInAt ||
        oldWidget.day.checkOutAt != widget.day.checkOutAt ||
        oldWidget.day.isLateMark != widget.day.isLateMark ||
        oldWidget.day.lateByMinutes != widget.day.lateByMinutes ||
        oldWidget.day.logLabel != widget.day.logLabel ||
        oldWidget.tone.color != widget.tone.color) {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        if (widget.day.checkInAt != null) return _punchLog(widget.day);
        return _statusLog();
      },
    );
  }

  Widget _punchLog(AttendanceCalendarDay day) {
    final start = _dayPercent(day.checkInAt!);
    final end = day.checkOutAt == null
        ? (start + 0.03).clamp(0.0, 1.0)
        : _dayPercent(day.checkOutAt!);
    final from = start <= end ? start : end;
    final span = (end - start).abs().clamp(0.03, 1.0);
    final late = day.isLateMark;
    final color = late ? const Color(0xFFE08A2C) : const Color(0xFF1FA37A);
    final out = day.checkOutAt == null ? 'working' : istClock(day.checkOutAt);
    final label =
        '${istClock(day.checkInAt)} – $out${late ? ' · late ${day.lateByMinutes}m' : ''}';

    return Column(
      children: [
        SizedBox(
          height: 12,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final track = constraints.maxWidth;
              final barWidth = track * span * _progress.value;
              final barLeft = track * from;
              final dotLeft = (barLeft + barWidth - 4).clamp(0.0, track - 8);
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6E8EA),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Positioned(
                    left: barLeft,
                    child: Container(
                      width: barWidth,
                      height: 4,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Positioned(
                    left: dotLeft,
                    child: Opacity(
                      opacity: _progress.value,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: FontFamily.interFor(FontWeight.w500),
            fontSize: 10,
            color: late ? color : AppColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _statusLog() {
    final tone = widget.tone;
    return Row(
      children: [
        Expanded(child: _line(tone.color, Alignment.centerRight)),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tone.color),
          ),
          child: Text(
            widget.day.logLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: FontFamily.interFor(FontWeight.w600),
              fontSize: 10,
              color: tone.color,
            ),
          ),
        ),
        Expanded(child: _line(tone.color, Alignment.centerLeft)),
      ],
    );
  }

  double _dayPercent(DateTime value) {
    final ist = value.toUtc().add(const Duration(hours: 5, minutes: 30));
    final minutes = ist.hour * 60 + ist.minute;
    return ((minutes - 360) / 1020).clamp(0.0, 1.0);
  }

  Widget _line(Color color, Alignment alignment) {
    return Align(
      alignment: alignment,
      child: FractionallySizedBox(
        widthFactor: _progress.value,
        child: Container(height: 1.5, color: color.withValues(alpha: 0.55)),
      ),
    );
  }
}

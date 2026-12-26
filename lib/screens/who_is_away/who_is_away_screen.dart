import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/calendar_model.dart';
import 'package:trackora/screens/who_is_away/providers/who_is_away_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class WhoIsAwayScreen extends StatefulWidget {
  const WhoIsAwayScreen({super.key});

  @override
  State<WhoIsAwayScreen> createState() => _WhoIsAwayScreenState();
}

class _WhoIsAwayScreenState extends State<WhoIsAwayScreen> {
  static const _orange = Color(0xFFE8833A);
  static const _orangeBg = Color(0xFFFFF1E3);
  // holiday ka apna alag rang, leave (orange) se alag
  static const _holiday = Color(0xFFD6336C);
  static const _holidayLight = Color(0xFFF06595);
  static const _holidayBg = Color(0xFFFFE8F0);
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

  @override
  void initState() {
    super.initState();
    final provider = context.read<WhoIsAwayProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.load();
    });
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

  Color _typeColor(AwayType type) => switch (type) {
    AwayType.leave => _orange,
    AwayType.wfh => const Color(0xFF6C5FC7),
    AwayType.onDuty => const Color(0xFF2F80ED),
    AwayType.other => AppColors.muted,
  };

  String _typeLabel(AwayType type) => switch (type) {
    AwayType.leave => 'Leave',
    AwayType.wfh => 'WFH',
    AwayType.onDuty => 'On duty',
    AwayType.other => 'Away',
  };

  BoxDecoration get _cardDecoration => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.border),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WhoIsAwayProvider>();
    final selected = provider.selected;
    final entries = provider.entriesFor(selected);
    final holiday = provider.holidayFor(selected);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Who is away',
        showAction: false,
        onTap: null,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.appColor,
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _calendar(provider),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${selected.day} ${_months[selected.month - 1]}',
                        style: _text(16, weight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      '${entries.length} away',
                      style: _text(
                        12,
                        weight: FontWeight.w700,
                        color: AppColors.appColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (holiday != null) _holidayCard(holiday),
                if (provider.tooManyAway(selected))
                  _banner(
                    Icons.warning_amber_rounded,
                    'More than ${provider.warnPercent}% of the team is away',
                  ),
                if (provider.errorMessage != null)
                  Column(
                    children: [
                      Text(
                        provider.errorMessage!,
                        textAlign: TextAlign.center,
                        style: _text(13, color: AppColors.muted),
                      ),
                      TextButton(
                        onPressed: provider.load,
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                else if (entries.isEmpty && !provider.isLoading)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: _cardDecoration,
                    child: Text(
                      'Everyone is available',
                      textAlign: TextAlign.center,
                      style: _text(13, color: AppColors.muted),
                    ),
                  )
                else
                  for (final entry in entries) _personTile(entry),
                const SizedBox(height: 8),
                _warningSetting(provider),
              ],
            ),
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _calendar(WhoIsAwayProvider provider) {
    final month = provider.month;
    final offset = DateTime(month.year, month.month, 1).weekday % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((offset + days) / 7).ceil();

    return GestureDetector(
      // swipe se month badlo
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity.abs() < 200) return;
        provider.changeMonth(velocity < 0 ? 1 : -1);
      },
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.appColor.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            _monthHeader(provider),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: Center(
                            child: Text(
                              [
                                'Sun',
                                'Mon',
                                'Tue',
                                'Wed',
                                'Thu',
                                'Fri',
                                'Sat',
                              ][i],
                              style: _text(
                                11,
                                weight: FontWeight.w700,
                                color: i == 0
                                    ? Colors.redAccent
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (var row = 0; row < rows; row++)
                    Row(
                      children: [
                        for (var col = 0; col < 7; col++)
                          Expanded(
                            child: _slot(
                              provider,
                              row * 7 + col - offset + 1,
                              days,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: _legend(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthHeader(WhoIsAwayProvider provider) {
    final month = provider.month;

    Widget arrow(IconData icon, int step) => Material(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => provider.changeMonth(step),
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.appColor,
            Color.lerp(AppColors.appColor, Colors.black, 0.25)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _months[month.month - 1],
                  style: _text(
                    20,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${month.year}',
                  style: _text(12, color: Colors.white.withValues(alpha: 0.8)),
                ),
              ],
            ),
          ),
          arrow(Icons.chevron_left_rounded, -1),
          const SizedBox(width: 8),
          arrow(Icons.chevron_right_rounded, 1),
        ],
      ),
    );
  }

  Widget _slot(WhoIsAwayProvider provider, int d, int days) {
    if (d < 1 || d > days) return const SizedBox(height: 56);
    final month = provider.month;
    return _dayCell(provider, DateTime(month.year, month.month, d));
  }

  Widget _dayCell(WhoIsAwayProvider provider, DateTime day) {
    final now = DateTime.now();
    final isToday = day == DateTime(now.year, now.month, now.day);
    final selected = day == provider.selected;
    final holiday = provider.holidayFor(day) != null;
    final entries = provider.entriesFor(day);

    Color background = Colors.transparent;
    if (holiday) background = _holidayBg;
    if (selected) background = AppColors.appColor;

    Color textColor = day.weekday == DateTime.sunday
        ? Colors.redAccent
        : AppColors.title;
    if (holiday) textColor = _holiday;
    if (selected) textColor = Colors.white;

    final badge = entries.isEmpty
        ? null
        : provider.tooManyAway(day)
        ? Colors.redAccent
        : _typeColor(entries.first.type);

    return InkWell(
      onTap: () => provider.selectDay(day),
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: background,
                    // holiday ka shape gol nahi, rounded square
                    gradient: holiday && selected
                        ? const LinearGradient(
                            colors: [_holidayLight, _holiday],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(holiday ? 11 : 17),
                    border: isToday && !selected
                        ? Border.all(color: AppColors.appColor, width: 1.5)
                        : null,
                  ),
                  child: Text(
                    '${day.day}',
                    style: _text(13, weight: FontWeight.w800, color: textColor),
                  ),
                ),
                if (holiday)
                  Positioned(
                    top: -5,
                    right: -5,
                    child: Container(
                      padding: const EdgeInsets.all(1.5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 11,
                        color: _holiday,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            // kitne log away hai uska count
            SizedBox(
              height: 14,
              child: badge == null
                  ? null
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      width: 22,
                      decoration: BoxDecoration(
                        color: badge.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FittedBox(
                        child: Text(
                          '${entries.length}',
                          style: _text(
                            9,
                            weight: FontWeight.w800,
                            color: badge,
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend() {
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: color),
        const SizedBox(width: 5),
        Text(label, style: _text(11, color: AppColors.muted)),
      ],
    );

    return Wrap(
      spacing: 16,
      alignment: WrapAlignment.center,
      children: [
        for (final type in [AwayType.leave, AwayType.wfh, AwayType.onDuty])
          item(_typeColor(type), _typeLabel(type)),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, size: 13, color: _holiday),
            const SizedBox(width: 3),
            Text('Holiday', style: _text(11, color: AppColors.muted)),
          ],
        ),
      ],
    );
  }

  Widget _holidayCard(String name) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_holidayLight, _holiday],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _holiday.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -18,
            child: Icon(
              Icons.celebration_rounded,
              size: 84,
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.celebration_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HOLIDAY',
                        style: _text(
                          10,
                          weight: FontWeight.w800,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        name,
                        style: _text(
                          15,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(IconData icon, String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _orangeBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: _orange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: _text(12, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _personTile(AwayEntry entry) {
    final color = _typeColor(entry.type);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration,
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Text(
              entry.name.isEmpty ? '?' : entry.name[0].toUpperCase(),
              style: _text(14, weight: FontWeight.w800, color: color),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name, style: _text(13, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  entry.employeeCode,
                  style: _text(11, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              entry.halfDay
                  ? '${_typeLabel(entry.type)} · ½'
                  : _typeLabel(entry.type),
              style: _text(11, weight: FontWeight.w800, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _warningSetting(WhoIsAwayProvider provider) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration,
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Warn when team away is more than (0 = off)',
              style: _text(12, color: AppColors.muted),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 74,
            child: TextFormField(
              initialValue: '${provider.warnPercent}',
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: _text(13, weight: FontWeight.w800),
              decoration: InputDecoration(
                suffixText: '%',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: (value) =>
                  provider.setWarnPercent(int.tryParse(value) ?? 0),
            ),
          ),
        ],
      ),
    );
  }
}

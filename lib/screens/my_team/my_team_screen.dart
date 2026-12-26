import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/my_team_model.dart';
import 'package:trackora/screens/my_team/providers/my_team_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

const _green = Color(0xFF137A55);
const _red = Color(0xFFC2255C);
const _orange = Color(0xFFB4541F);
const _purple = Color(0xFF4C46B0);
const _blue = Color(0xFF1C6FB5);
const _grey = Color(0xFF7A8785);
const _months = [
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

/// Calendar cell aur status pill ka rang
Color _statusColor(String? status) => switch (status) {
  'PRESENT' => _green,
  'ABSENT' => _red,
  'HALF_DAY' => _orange,
  'MISSED_PUNCH' => _blue,
  'ON_LEAVE' => _purple,
  _ => _grey,
};

String _statusLabel(String? status) => switch (status) {
  'PRESENT' => 'Present',
  'ABSENT' => 'Absent',
  'HALF_DAY' => 'Half day',
  'MISSED_PUNCH' => 'Missed punch',
  'ON_LEAVE' => 'On leave',
  'WEEKLY_OFF' => 'Week off',
  'HOLIDAY' => 'Holiday',
  _ => 'Not marked',
};

class MyTeamScreen extends StatefulWidget {
  const MyTeamScreen({super.key});

  @override
  State<MyTeamScreen> createState() => _MyTeamScreenState();
}

class _MyTeamScreenState extends State<MyTeamScreen> {
  static const double _nameWidth = 112;
  static const double _cellWidth = 38;
  static const double _rowHeight = 46;

  final _searchController = TextEditingController();
  final _headScroll = ScrollController();
  final _bodyScroll = ScrollController();
  int _tab = 0; // 0 = team, 1 = calendar

  @override
  void initState() {
    super.initState();
    // header aur rows ka horizontal scroll saath me
    _bodyScroll.addListener(() {
      if (_headScroll.hasClients) _headScroll.jumpTo(_bodyScroll.offset);
    });
    final provider = context.read<MyTeamProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _headScroll.dispose();
    _bodyScroll.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 250) {
      context.read<MyTeamProvider>().loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MyTeamProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'My Team',
        showAction: false,
        onTap: null,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _topBar(provider),
              Expanded(
                child: provider.errorMessage != null
                    ? _error(provider)
                    : NotificationListener<ScrollNotification>(
                        onNotification: _onScroll,
                        child: _tab == 0
                            ? _teamTab(provider)
                            : _calendarTab(provider),
                      ),
              ),
            ],
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _topBar(MyTeamProvider provider) {
    Widget tab(String label, int index) => Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _tab == index ? AppColors.appColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: _text(
              12,
              weight: FontWeight.w800,
              color: _tab == index ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );

    void changeMonth(int step) {
      _searchController.clear();
      provider.search('');
      provider.changeMonth(step);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${provider.total} people · ${_months[provider.month.month - 1]} ${provider.month.year}',
                  style: _text(13, weight: FontWeight.w800),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => changeMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => changeMonth(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          TextField(
            controller: _searchController,
            onChanged: provider.search,
            style: _text(13),
            decoration: InputDecoration(
              hintText: 'Search name or code',
              hintStyle: _text(13, color: AppColors.muted),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.appColor),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(children: [tab('Team', 0), tab('Calendar', 1)]),
          ),
        ],
      ),
    );
  }

  Widget _error(MyTeamProvider provider) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(provider.errorMessage!, style: _text(13, color: AppColors.muted)),
        TextButton(onPressed: provider.load, child: const Text('Retry')),
      ],
    ),
  );

  // ---------------- Team tab ----------------

  Widget _teamTab(MyTeamProvider provider) {
    final members = provider.members;
    final showSummary = provider.query.trim().isEmpty;
    final onLeave = provider.byFilter(TeamFilter.onLeave);
    final notIn = provider.byFilter(TeamFilter.notIn);

    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: provider.load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.list(
              children: [
                if (showSummary) ...[
                  _stats(provider),
                  if (provider.isCurrentMonth &&
                      provider.filter == TeamFilter.all) ...[
                    if (onLeave.isNotEmpty) _people('On leave today', onLeave),
                    if (notIn.isNotEmpty) _people('Not in yet', notIn),
                  ],
                  const SizedBox(height: 14),
                ],
                Text(
                  'Team members (${provider.isFiltering ? members.length : provider.total})',
                  style: _text(14, weight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: members.length,
              itemBuilder: (_, i) => _memberCard(provider, members[i]),
            ),
          ),
          SliverToBoxAdapter(child: _footer(provider)),
        ],
      ),
    );
  }

  Widget _stats(MyTeamProvider provider) {
    final current = provider.isCurrentMonth;
    String value(int count) => provider.summaryReady ? '$count' : '–';

    Widget card(
      String label,
      int count,
      IconData icon,
      Color color,
      TeamFilter filter,
    ) {
      final selected = provider.filter == filter;
      return Expanded(
        child: GestureDetector(
          // card dabane se list filter hogi
          onTap: current ? () => provider.toggleFilter(filter) : null,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? color : color.withValues(alpha: 0.22),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value(count),
                        style: _text(20, weight: FontWeight.w800),
                      ),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    int n(TeamFilter f) => provider.byFilter(f).length;

    return Column(
      children: [
        Row(
          children: [
            card(
              current ? 'In today' : 'Present days',
              current ? n(TeamFilter.inToday) : provider.monthPresent,
              Icons.how_to_reg_outlined,
              _green,
              TeamFilter.inToday,
            ),
            const SizedBox(width: 10),
            card(
              current ? 'Late arrivals' : 'Late marks',
              current ? n(TeamFilter.late) : provider.monthLate,
              Icons.schedule_rounded,
              _orange,
              TeamFilter.late,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            card(
              current ? 'Not in yet' : 'Absent days',
              current ? n(TeamFilter.notIn) : provider.monthAbsent,
              Icons.login_rounded,
              _red,
              TeamFilter.notIn,
            ),
            const SizedBox(width: 10),
            card(
              current ? 'On leave' : 'Leave days',
              current ? n(TeamFilter.onLeave) : provider.monthLeave,
              Icons.person_off_outlined,
              _purple,
              TeamFilter.onLeave,
            ),
          ],
        ),
      ],
    );
  }

  Widget _people(String title, List<MyTeamMember> list) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _text(13, weight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final member in list.take(5))
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 42,
                    child: Column(
                      children: [
                        _avatar(member, 38),
                        const SizedBox(height: 4),
                        Text(
                          member.firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _text(10, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              if (list.length > 5)
                Flexible(
                  child: Text(
                    '+${list.length - 5}',
                    style: _text(
                      12,
                      weight: FontWeight.w800,
                      color: AppColors.appColor,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatar(MyTeamMember member, double size) {
    const colors = [_red, _orange, _purple, _blue, _green];
    final color = colors[member.employeeCode.hashCode.abs() % colors.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        member.initials,
        style: _text(12, weight: FontWeight.w800, color: color),
      ),
    );
  }

  Widget _memberCard(MyTeamProvider provider, MyTeamMember member) {
    final current = provider.isCurrentMonth;
    final day = member.days[provider.today];
    final notIn = day?.status == null || day?.status == 'ABSENT';
    final color = notIn ? _blue : _statusColor(day?.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _avatar(member, 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: _text(13, weight: FontWeight.w800)),
                Text(
                  member.department,
                  style: _text(11, color: AppColors.muted),
                ),
                Text(
                  '${member.branch} · ${member.employeeCode}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(10, color: AppColors.muted),
                ),
                if (!current)
                  Text(
                    'P ${member.present} · A ${member.absent} · L ${member.leave} · Late ${member.lateCount}',
                    style: _text(
                      10,
                      weight: FontWeight.w700,
                      color: AppColors.appColor,
                    ),
                  ),
              ],
            ),
          ),
          if (current)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                notIn ? 'Not in yet' : _statusLabel(day?.status),
                style: _text(10, weight: FontWeight.w800, color: color),
              ),
            ),
        ],
      ),
    );
  }

  Widget _footer(MyTeamProvider provider) {
    if (provider.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (!provider.isFiltering && provider.hasMore && !provider.isLoading) {
      return TextButton(
        onPressed: () => provider.loadMore(retry: true),
        child: Text(provider.loadMoreFailed ? 'Retry' : 'Load more'),
      );
    }
    return const SizedBox(height: 24);
  }

  // ---------------- Calendar tab ----------------

  Widget _calendarTab(MyTeamProvider provider) {
    final members = provider.members;
    final dates = provider.dates;

    Widget legend(String status, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: _statusColor(status)),
        const SizedBox(width: 4),
        Text(label, style: _text(10, color: AppColors.muted)),
      ],
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              legend('PRESENT', 'Present'),
              legend('ABSENT', 'Absent'),
              legend('HALF_DAY', 'Half day'),
              legend('ON_LEAVE', 'Leave'),
              legend('MISSED_PUNCH', 'Missed punch'),
              legend('WEEKLY_OFF', 'Week off / holiday'),
            ],
          ),
        ),
        // date wala header upar chipka rahega
        Container(
          color: Colors.white,
          height: _rowHeight,
          child: Row(
            children: [
              SizedBox(
                width: _nameWidth,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    'Employee',
                    style: _text(
                      11,
                      weight: FontWeight.w800,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _headScroll,
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Row(
                    children: [
                      for (final date in dates) _dateHead(provider, date),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: AppColors.border),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  color: Colors.white,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: _nameWidth,
                        child: Column(
                          children: [
                            for (final member in members)
                              Container(
                                height: _rowHeight,
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.only(
                                  left: 12,
                                  right: 4,
                                ),
                                child: Text(
                                  member.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: _text(11, weight: FontWeight.w700),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _bodyScroll,
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            children: [
                              for (final member in members)
                                Row(
                                  children: [
                                    for (final date in dates)
                                      _cell(member, date),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _footer(provider),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dateHead(MyTeamProvider provider, String date) {
    final day = DateTime.parse(date);
    final isToday = date == provider.today;
    return SizedBox(
      width: _cellWidth,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
            style: _text(10, color: AppColors.muted),
          ),
          Text(
            '${day.day}',
            style: _text(
              12,
              weight: FontWeight.w800,
              color: isToday ? AppColors.appColor : AppColors.title,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(MyTeamMember member, String date) {
    final day = member.days[date];
    final marked = day?.status != null;
    final color = _statusColor(day?.status);

    return GestureDetector(
      onTap: marked ? () => _showDay(member, day!) : null,
      child: SizedBox(
        width: _cellWidth,
        height: _rowHeight,
        child: Center(
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: marked ? color.withValues(alpha: 0.13) : null,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: marked
                    ? color.withValues(alpha: 0.35)
                    : AppColors.border,
              ),
            ),
            child: Text(
              marked ? day!.code : '',
              style: _text(9, weight: FontWeight.w800, color: color),
            ),
          ),
        ),
      ),
    );
  }

  void _showDay(MyTeamMember member, MyTeamDay day) {
    final date = DateTime.parse(day.date);
    String time(int m) => '${m ~/ 60}h ${m % 60}m';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(member.name, style: _text(16, weight: FontWeight.w800)),
              Text(
                '${date.day} ${_months[date.month - 1]} ${date.year}',
                style: _text(12, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Text(
                _statusLabel(day.status),
                style: _text(
                  14,
                  weight: FontWeight.w800,
                  color: _statusColor(day.status),
                ),
              ),
              if (day.lateByMinutes > 0)
                Text('Late by ${time(day.lateByMinutes)}', style: _text(12)),
              if (day.overtimeMinutes > 0)
                Text('Overtime ${time(day.overtimeMinutes)}', style: _text(12)),
            ],
          ),
        ),
      ),
    );
  }
}

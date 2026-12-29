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
const _violet = Color(0xFFA23CC0);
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

/// Calendar cell ka rang, API sirf code bhejti hai
Color _codeColor(String code) => switch (code) {
  'P' => _green,
  'A' => _red,
  'HD' => _orange,
  'MP' => _blue,
  'WO' || 'H' || '' => _grey,
  _ => _purple,
};

String _codeLabel(String code) => switch (code) {
  'P' => 'Present',
  'A' => 'Absent',
  'HD' => 'Half day',
  'MP' => 'Missed punch',
  'WO' => 'Week off',
  'H' => 'Holiday',
  '' => 'Not marked',
  _ => 'Leave ($code)',
};

Color _stateColor(String state) {
  if (state == 'NOT_IN_YET') return _blue;
  if (state.contains('LEAVE')) return _purple;
  if (state.contains('LATE')) return _orange;
  if (state.contains('ABSENT')) return _red;
  if (state.contains('OFF') || state.contains('HOLIDAY') || state.isEmpty) {
    return _grey;
  }
  return _green;
}

String _stateLabel(String state) {
  if (state.isEmpty) return 'Not marked';
  final text = state.toLowerCase().replaceAll('_', ' ');
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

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
                    : _tab == 0
                    ? _teamTab(provider)
                    : _calendarTab(provider),
              ),
            ],
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _topBar(MyTeamProvider provider) {
    Widget relation(String label, TeamRelation value) {
      final selected = provider.relation == value;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => provider.changeRelation(value),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selected ? AppColors.appColor : AppColors.border,
                  width: selected ? 2 : 1,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _text(
                      12,
                      weight: FontWeight.w800,
                      color: selected ? AppColors.appColor : AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.appColor
                        : _grey.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${provider.countOf(value)}',
                    style: _text(
                      10,
                      weight: FontWeight.w800,
                      color: selected ? Colors.white : AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              relation('Direct', TeamRelation.direct),
              relation('Indirect', TeamRelation.indirect),
              relation('Peers', TeamRelation.peers),
            ],
          ),
          const SizedBox(height: 4),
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
                onPressed: () => provider.changeMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => provider.changeMonth(1),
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
                  _stats(provider.summary),
                  _onLeaveCard(provider.onLeave),
                  _pendingCard(provider.pending),
                  const SizedBox(height: 14),
                ],
                Text(
                  'Team members (${members.length})',
                  style: _text(14, weight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (members.isEmpty && !provider.isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No team members found',
                        style: _text(13, color: AppColors.muted),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList.builder(
              itemCount: members.length,
              itemBuilder: (_, i) => _memberCard(provider, members[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stats(TeamSummary summary) {
    Widget box(String label, int count, IconData icon, Color color) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: color),
                  const Spacer(),
                  CircleAvatar(radius: 3.5, backgroundColor: color),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 30,
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _text(11),
                ),
              ),
              const SizedBox(height: 4),
              Text('$count', style: _text(20, weight: FontWeight.w800)),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        box(
          'On-time arrivals',
          summary.onTime,
          Icons.how_to_reg_outlined,
          _blue,
        ),
        const SizedBox(width: 10),
        box('Late arrivals', summary.late, Icons.schedule_rounded, _violet),
        const SizedBox(width: 10),
        box('Remote check-ins', summary.remote, Icons.home_outlined, _green),
      ],
    );
  }

  Widget _section(String title, Widget child) {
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
          child,
        ],
      ),
    );
  }

  Widget _onLeaveCard(List<TeamPerson> list) {
    return _section(
      'Employees on leave',
      list.isEmpty
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7EC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _orange.withValues(alpha: 0.35)),
              ),
              child: Text(
                'No employee is off today.',
                style: _text(12, color: _orange),
              ),
            )
          : _people(list),
    );
  }

  Widget _pendingCard(List<TeamPerson> list) {
    return _section(
      'Pending check-ins',
      list.isEmpty
          ? Text(
              'Everyone has checked in.',
              style: _text(12, color: AppColors.muted),
            )
          : _people(list),
    );
  }

  Widget _people(List<TeamPerson> list) {
    return Row(
      children: [
        for (final person in list.take(5))
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: SizedBox(
              width: 42,
              child: Column(
                children: [
                  _avatar(person.id, person.initials, 38),
                  const SizedBox(height: 4),
                  Text(
                    person.firstName,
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
              '+${list.length - 5} more',
              style: _text(
                12,
                weight: FontWeight.w800,
                color: AppColors.appColor,
              ),
            ),
          ),
      ],
    );
  }

  Widget _avatar(String key, String initials, double size) {
    const colors = [_red, _orange, _purple, _blue, _green];
    final color = colors[key.hashCode.abs() % colors.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        initials,
        style: _text(12, weight: FontWeight.w800, color: color),
      ),
    );
  }

  Widget _memberCard(MyTeamProvider provider, MyTeamMember member) {
    final current = provider.isCurrentMonth;
    final color = _stateColor(member.todayState);
    final role = [
      member.designation,
      member.department,
    ].where((e) => e.isNotEmpty).join(' · ');
    final place = [
      member.branch,
      member.employeeCode,
    ].where((e) => e.isNotEmpty).join(' · ');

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
          _avatar(member.id, member.initials, 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: _text(13, weight: FontWeight.w800)),
                if (role.isNotEmpty)
                  Text(role, style: _text(11, color: AppColors.muted)),
                if (place.isNotEmpty)
                  Text(
                    place,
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
                _stateLabel(member.todayState),
                style: _text(10, weight: FontWeight.w800, color: color),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------- Calendar tab ----------------

  Widget _yearPicker(MyTeamProvider provider) {
    final now = DateTime.now().year;
    final years = {for (var y = now - 4; y <= now; y++) y, provider.month.year}
        .toList()
      ..sort((a, b) => b.compareTo(a));

    return Row(
      children: [
        Text('Year', style: _text(12, weight: FontWeight.w700)),
        const SizedBox(width: 10),
        Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: provider.month.year,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
              style: _text(12, weight: FontWeight.w700),
              items: [
                for (final y in years)
                  DropdownMenuItem(value: y, child: Text('$y')),
              ],
              onChanged: provider.isLoading
                  ? null
                  : (y) {
                      if (y != null) provider.changeYear(y);
                    },
            ),
          ),
        ),
      ],
    );
  }

  Widget _calendarTab(MyTeamProvider provider) {
    final members = provider.members;
    final dates = provider.dates;

    Widget legend(String code, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: _codeColor(code)),
        const SizedBox(width: 4),
        Text(label, style: _text(10, color: AppColors.muted)),
      ],
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _yearPicker(provider),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              legend('P', 'Present'),
              legend('A', 'Absent'),
              legend('HD', 'Half day'),
              legend('L', 'Leave'),
              legend('MP', 'Missed punch'),
              legend('WO', 'Week off / holiday'),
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
            padding: const EdgeInsets.only(bottom: 24),
            child: Container(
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
                            padding: const EdgeInsets.only(left: 12, right: 4),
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
                                for (final date in dates) _cell(member, date),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dateHead(MyTeamProvider provider, String date) {
    final day = DateTime.tryParse(date);
    final isToday = date == provider.today;
    return SizedBox(
      width: _cellWidth,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            day == null ? '' : ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
            style: _text(10, color: AppColors.muted),
          ),
          Text(
            day == null ? date : '${day.day}',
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
    final marked = day?.isMarked == true;
    final color = _codeColor(day?.code ?? '');

    return GestureDetector(
      onTap: marked ? () => _showDay(member, day!) : null,
      child: SizedBox(
        width: _cellWidth,
        height: _rowHeight,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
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
              if (day?.isLateMark == true)
                const Positioned(
                  top: -2,
                  right: -2,
                  child: CircleAvatar(radius: 3.5, backgroundColor: _orange),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDay(MyTeamMember member, MyTeamDay day) {
    final date = DateTime.tryParse(day.date);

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
                date == null
                    ? day.date
                    : '${date.day} ${_months[date.month - 1]} ${date.year}',
                style: _text(12, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Text(
                _codeLabel(day.code),
                style: _text(
                  14,
                  weight: FontWeight.w800,
                  color: _codeColor(day.code),
                ),
              ),
              if (day.isLateMark)
                Text('Late mark', style: _text(12, color: _orange)),
              if (day.unpaidLeave)
                Text('Unpaid leave', style: _text(12, color: _red)),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/constants/app_images.dart';
import 'package:trackora/data/models/home_dashboard_model.dart';
import 'package:trackora/data/models/leave_model.dart';
import 'package:trackora/screens/bottom-bar/bottm_bar_screen.dart';
import 'package:trackora/screens/home/providers/home_provider.dart';
import 'package:trackora/screens/approvals/providers/approval_provider.dart';
import 'package:trackora/screens/notifications/providers/notification_provider.dart';

import '../../app/routes.dart';
import 'package:trackora/core/constants/App_Font.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    debugPrint('🔄 HomeScreen BUILD');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _HomeStyle.pageBg,
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: AppColors.appColor,
            onRefresh: () => Future.wait([
              context.read<HomeProvider>().refreshSession(),
              context.read<NotificationProvider>().load(),
              context.read<ApprovalProvider>().loadCount(),
            ]),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
              children: const [
                _PunchInCard(),
                _SummaryGrid(),
                SizedBox(height: 12),
                _OnLeaveTodaySection(),
                SizedBox(height: 12),
                _UpcomingHolidaysSection(),
                SizedBox(height: 12),
                _TasksStrip(),
                SizedBox(height: 12),
                _LeaveBalancesSection(),
                SizedBox(height: 12),
                _RecentLeaveSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeStyle {
  static const pageBg = Color(0xFFF7F9F9);
  static const border = Color(0xFFE8EEED);
  static const title = Color(0xFF1F2A30);
  static const muted = Color(0xFF6B7280);
  static const subtle = Color(0xFF9CA3AF);
  static const mint = Color(0xFFE8F3F1);
  static const success = Color(0xFF16A37F);
  static const orange = Color(0xFFF28C38);
  static const orangeBg = Color(0xFFFFF3E8);
  static const red = Color(0xFFEF4462);

  static BoxDecoration card({double radius = 16}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF1B6B63).withValues(alpha: 0.05),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ],
  );

  static TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = title,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: FontFamily.interFor(weight),
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
  );
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid();

  @override
  Widget build(BuildContext context) {
    debugPrint('🔄 SummaryGrid BUILD');

    // final home = context.watch<HomeProvider>();
    final summary = context
        .select<
          HomeProvider,
          ({
            int pendingLeaveCount,
            String attendanceStatusLabel,
            bool isAdmin,
            bool isManager,
            int peopleCount,
            int leaveLeftTotal,
            int dashboardPresent,
            int dashboardTracked,
            int dashboardLate,
            int dashboardNotIn,
            int dashboardOnLeave,
            int dashboardPendingTotal,
            int dashboardWaitingOnMe,
            int dashboardHeadcount,
            int dashboardJoinersThisMonth,
            num dashboardAttritionPercent,
          })
        >(
          (home) => (
            pendingLeaveCount: home.pendingLeaveCount,
            attendanceStatusLabel: home.attendanceStatusLabel,
            isAdmin: home.isAdmin,
            isManager: home.isManager,
            peopleCount: home.peopleCount,
            leaveLeftTotal: home.leaveLeftTotal,
            dashboardPresent: home.dashboardPresent,
            dashboardTracked: home.dashboardTracked,
            dashboardLate: home.dashboardLate,
            dashboardNotIn: home.dashboardNotIn,
            dashboardOnLeave: home.dashboardOnLeave,
            dashboardPendingTotal: home.dashboardPendingTotal,
            dashboardWaitingOnMe: home.dashboardWaitingOnMe,
            dashboardHeadcount: home.dashboardHeadcount,
            dashboardJoinersThisMonth: home.dashboardJoinersThisMonth,
            dashboardAttritionPercent: home.dashboardAttritionPercent,
          ),
        );
    final pending = summary.pendingLeaveCount;

    if (summary.isManager) {
      return Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Present today',
                    value:
                        '${summary.dashboardPresent}/${summary.dashboardTracked}',
                    icon: Icons.how_to_reg_outlined,
                    iconColor: AppColors.appColor,
                    iconBg: const Color(0xFFD8EEEA),
                    cardColor: const Color(0xFFF2FAF8),
                    borderColor: const Color(0xFFC5E4DE),
                    valueColor: AppColors.appColor,
                    accent: AppColors.appColor,
                    footer: _DotFooter(
                      text:
                          '${summary.dashboardLate} late · ${summary.dashboardNotIn} not punched in',
                      color: _HomeStyle.success,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'On leave today',
                    value: '${summary.dashboardOnLeave}',
                    icon: Icons.event_busy_outlined,
                    iconColor: _HomeStyle.orange,
                    iconBg: const Color(0xFFFFE4CC),
                    cardColor: const Color(0xFFFFF7F0),
                    borderColor: const Color(0xFFF3D2B0),
                    valueColor: const Color(0xFFD97706),
                    accent: _HomeStyle.orange,
                    footer: _DotFooter(
                      text:
                          '${summary.dashboardPendingTotal} leave request(s) pending',
                      color: _HomeStyle.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Waiting on you',
                    value: '${summary.dashboardWaitingOnMe}',
                    icon: Icons.done_all_rounded,
                    iconColor: const Color(0xFF6D5BD0),
                    iconBg: const Color(0xFFE4DDF8),
                    cardColor: const Color(0xFFF6F3FC),
                    borderColor: const Color(0xFFD5CCF0),
                    valueColor: const Color(0xFF5B4BB5),
                    accent: const Color(0xFF6D5BD0),
                    footer: _DotFooter(
                      text:
                          '${summary.dashboardPendingTotal} pending in your teams',
                      color: const Color(0xFF6D5BD0),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'Headcount',
                    value: '${summary.dashboardHeadcount}',
                    icon: Icons.groups_rounded,
                    iconColor: const Color(0xFF0F8F78),
                    iconBg: const Color(0xFFCFF3E8),
                    cardColor: const Color(0xFFEFFAF6),
                    borderColor: const Color(0xFFBFE6D8),
                    valueColor: const Color(0xFF0F8F78),
                    accent: const Color(0xFF16C79A),
                    footer: _DotFooter(
                      text:
                          '${summary.dashboardJoinersThisMonth} joined this month · ${summary.dashboardAttritionPercent}% attrition',
                      color: const Color(0xFF16C79A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Today',
                  value: summary.attendanceStatusLabel,
                  icon: Icons.schedule_rounded,
                  iconColor: AppColors.appColor,
                  iconBg: _HomeStyle.mint,
                  footer: const _DotFooter(
                    text: 'Live sync active',
                    color: Color(0xFFD1D5DB),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  title: 'Pending leave',
                  value: '$pending',
                  icon: Icons.pending_actions_rounded,
                  iconColor: _HomeStyle.orange,
                  iconBg: _HomeStyle.orangeBg,
                  footer: pending == 0
                      ? Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 13,
                              color: _HomeStyle.success,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'All cleared',
                              style: _HomeStyle.text(
                                11,
                                weight: FontWeight.w600,
                                color: _HomeStyle.success,
                              ),
                            ),
                          ],
                        )
                      : _DotFooter(
                          text: '$pending awaiting review',
                          color: _HomeStyle.orange,
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(child: _NetPayCard()),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  title: summary.isAdmin ? 'People' : 'Leave left',
                  value: summary.isAdmin
                      ? '${summary.peopleCount}'
                      : '${summary.leaveLeftTotal}',
                  icon: summary.isAdmin
                      ? Icons.groups_rounded
                      : Icons.event_available_rounded,
                  iconColor: AppColors.appColor,
                  iconBg: _HomeStyle.mint,
                  footer: _DotFooter(
                    text: summary.isAdmin
                        ? 'Active headcount'
                        : 'Days available',
                    color: const Color(0xFF16C79A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.footer,
    this.cardColor,
    this.borderColor,
    this.valueColor,
    this.accent,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Widget footer;
  final Color? cardColor;
  final Color? borderColor;
  final Color? valueColor;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final decoration = cardColor == null
        ? _HomeStyle.card()
        : BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor ?? _HomeStyle.border),
            boxShadow: [
              BoxShadow(
                color: (accent ?? const Color(0xFF1B6B63)).withValues(
                  alpha: 0.10,
                ),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (accent != null)
            Container(height: 4, width: double.infinity, color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _HomeStyle.text(
                          13,
                          weight: FontWeight.w600,
                          color: _HomeStyle.muted,
                        ),
                      ),
                    ),
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, size: 15, color: iconColor),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: _HomeStyle.text(
                      20,
                      weight: FontWeight.w700,
                      color: valueColor ?? _HomeStyle.title,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                footer,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DotFooter extends StatelessWidget {
  const _DotFooter({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _HomeStyle.text(11, color: _HomeStyle.subtle),
          ),
        ),
      ],
    );
  }
}

class _NetPayCard extends StatelessWidget {
  const _NetPayCard();

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3F9187), Color(0xFF2F7A72)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B6B63).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -40,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Net pay',
                        style: _HomeStyle.text(
                          13,
                          weight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.payments_outlined,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    home.netPayText,
                    style: _HomeStyle.text(
                      22,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'MONTHLY',
                        style: _HomeStyle.text(
                          8,
                          weight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Disbursal batch',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _HomeStyle.text(
                          11,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TasksStrip extends StatelessWidget {
  const _TasksStrip();

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: _HomeStyle.card(),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _TaskStat(
              label: 'Today tasks',
              value: '${home.todayCount}',
              color: _HomeStyle.title,
            ),
            const VerticalDivider(width: 1, color: _HomeStyle.border),
            _TaskStat(
              label: 'Past unsolved',
              value: '${home.unsolvedCount}',
              color: _HomeStyle.orange,
            ),
            const VerticalDivider(width: 1, color: _HomeStyle.border),
            _TaskStat(
              label: 'Overdue',
              value: '${home.overdueCount}',
              color: _HomeStyle.red,
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskStat extends StatelessWidget {
  const _TaskStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _HomeStyle.text(
              12,
              weight: FontWeight.w600,
              color: _HomeStyle.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: _HomeStyle.text(17, weight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

const _punchGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF46998F), Color(0xFF2F7A72), Color(0xFF23635C)],
);

const _liveGreen = Color(0xFF7DFFB3);

/// Common gradient card. Ek hi AnimationController (6s loop) sab animations
/// ko drive karta hai. Saari periods 6s ko divide karti hain, isliye loop
/// seamless rehta hai.
class _PunchShell extends StatefulWidget {
  const _PunchShell({required this.builder});

  final Widget Function(BuildContext context, Animation<double> t) builder;

  @override
  State<_PunchShell> createState() => _PunchShellState();
}

class _PunchShellState extends State<_PunchShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: card ki animation ki wajah se poori screen repaint nahi hogi.
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: _punchGradient,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B6B63).withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            _Bubble(t: _c, size: 120, right: -36, top: -34, phase: 0),
            _Bubble(t: _c, size: 64, left: -18, bottom: -20, phase: 0.33),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: widget.builder(context, _c),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.t,
    required this.size,
    required this.phase,
    this.left,
    this.right,
    this.top,
    this.bottom,
  });

  final Animation<double> t;
  final double size;
  final double phase;
  final double? left, right, top, bottom;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: AnimatedBuilder(
        animation: t,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -8 * math.sin((t.value + phase) * 2 * math.pi)),
          child: child,
        ),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
      ),
    );
  }
}

/// Button/pill ke upar se guzarne wali halki chamak.
class _Shine extends StatelessWidget {
  const _Shine({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: 0.3,
          heightFactor: 1,
          child: AnimatedBuilder(
            animation: t,
            builder: (_, child) {
              final v = (((t.value * 2) % 1) / 0.6).clamp(0.0, 1.0);
              return FractionalTranslation(
                translation: Offset(-1 + 4.4 * v, 0),
                child: child,
              );
            },
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0x00FFFFFF),
                    Color(0x66FFFFFF),
                    Color(0x00FFFFFF),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ripple extends StatelessWidget {
  const _Ripple({required this.t, required this.shift});

  final Animation<double> t;
  final double shift;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      builder: (_, __) {
        final v = (t.value * 3 + shift) % 1;
        return Transform.scale(
          scale: 1 + 0.7 * v,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.5 * (1 - v)),
            ),
          ),
        );
      },
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      builder: (_, __) {
        final v = (t.value * 4) % 1;
        return Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _liveGreen,
            boxShadow: [
              BoxShadow(
                color: _liveGreen.withValues(alpha: 0.7 * (1 - v)),
                spreadRadius: 10 * v,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Punched-in card ke right side ki ghoomti hui ring + icon.
class _RingBadge extends StatelessWidget {
  const _RingBadge({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: t,
            builder: (_, __) => CustomPaint(
              size: const Size(76, 76),
              painter: _ArcPainter((t.value * 2) % 1),
            ),
          ),
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.16),
            ),
            child: const Icon(
              Icons.timer_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.turn);

  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(3);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = Colors.white.withValues(alpha: 0.18);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = _liveGreen;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    canvas.drawArc(
      rect,
      -math.pi / 2 + math.pi * 2 * turn,
      math.pi * 0.7,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.turn != turn;
}

/// Punched-out card ka check badge: pop hota hai, phir check draw hota hai (ek baar).
class _CheckBadge extends StatefulWidget {
  const _CheckBadge();

  @override
  State<_CheckBadge> createState() => _CheckBadgeState();
}

class _CheckBadgeState extends State<_CheckBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final pop = Curves.easeOutBack.transform(
          (_c.value / 0.5).clamp(0.0, 1.0),
        );
        final draw = Curves.easeOut.transform(
          ((_c.value - 0.4) / 0.6).clamp(0.0, 1.0),
        );
        return Transform.scale(
          scale: pop,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.18),
            ),
            child: CustomPaint(painter: _CheckPainter(draw)),
          ),
        );
      },
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.36);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _liveGreen;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress;
}

// ───────────────────────── 1) NOT PUNCHED IN ─────────────────────────

class _NotPunchedInCard extends StatelessWidget {
  const _NotPunchedInCard();

  @override
  Widget build(BuildContext context) {
    return _PunchShell(
      builder: (context, t) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Not Punched In',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Please punch in to start your day',
                  style: TextStyle(
                    fontFamily: FontFamily.poppinsSemiBold,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 76,
            height: 76,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                _Ripple(t: t, shift: 0),
                _Ripple(t: t, shift: 0.5),
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 6,
                  shadowColor: Colors.black38,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      Navigator.pushNamed(context, AppRoutes.faceVerify);
                    },
                    child: SizedBox(
                      width: 76,
                      height: 76,
                      child: ClipOval(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const Center(
                              child: Icon(
                                Icons.fingerprint,
                                size: 40,
                                color: AppColors.appColor,
                              ),
                            ),
                            _Shine(t: t),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── 2) PUNCHED IN ─────────────────────────

class _PunchedInCard extends StatelessWidget {
  const _PunchedInCard();

  @override
  Widget build(BuildContext context) {
    return _PunchShell(
      builder: (context, t) => Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _LiveDot(t: t),
                        const SizedBox(width: 8),
                        Text(
                          'PUNCHED IN',
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsBold,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Consumer sirf in 2 Text ko rebuild karta hai (har second),
                    // poora card nahi.
                    Consumer<HomeProvider>(
                      builder: (_, home, __) => Text(
                        home.punchInClock,
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsBold,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Consumer<HomeProvider>(
                      builder: (_, home, __) => Text(
                        'Working ${home.workingDuration}',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _RingBadge(t: t),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.faceVerify);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.appColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    icon: const Icon(Icons.timer_outlined, size: 20),
                    label: Text(
                      'PUNCH OUT',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  _Shine(t: t),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── 3) PUNCHED OUT ─────────────────────────

class _PunchedOutCard extends StatelessWidget {
  const _PunchedOutCard();

  @override
  Widget build(BuildContext context) {
    return _PunchShell(
      builder: (context, t) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.circle, color: _liveGreen, size: 9),
                    const SizedBox(width: 8),
                    Text(
                      'PUNCHED OUT',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsBold,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Consumer<HomeProvider>(
                  builder: (_, home, __) => Text(
                    home.punchOutClock,
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsBold,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Consumer<HomeProvider>(
                  builder: (_, home, __) => Text(
                    'Worked ${home.workingDuration}',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsSemiBold,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    'DAY CLOSED',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsBold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const _CheckBadge(),
        ],
      ),
    );
  }
}

class _PunchInCard extends StatelessWidget {
  const _PunchInCard();

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();
    if (!home.showPunchCard) {
      return const SizedBox.shrink();
    }
    final Widget card;
    if (home.isPunchedIn) {
      card = const _PunchedInCard();
    } else if (home.isPunchedOut) {
      card = const _PunchedOutCard();
    } else {
      card = const _NotPunchedInCard();
    }
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: card);
  }
}

// class _PunchedInCard extends StatelessWidget {
//   const _PunchedInCard();
//
//   @override
//   Widget build(BuildContext context) {
//     final home = context.watch<HomeProvider>();
//
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
//       decoration: BoxDecoration(
//         color: AppColors.appColor,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Column(
//         children: [
//            Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(Icons.circle, color: Color(0xFF7DFFB3), size: 10),
//               SizedBox(width: 8),
//               Text(
//                 'PUNCHED IN',
//                 style: TextStyle(
//                   fontSize: 13,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.white,
//                   letterSpacing: 1.1,
//
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 18),
//           Text(
//             home.punchInClock,
//             style: TextStyle(
//               fontSize: 40,
//               fontWeight: FontWeight.bold,
//               color: Colors.white,
//               letterSpacing: 1,
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Working ${home.workingDuration}',
//             style: TextStyle(
//               fontSize: 14,
//               fontWeight: FontWeight.w400,
//               color: Colors.white,
//             ),
//           ),
//           const SizedBox(height: 22),
//           SizedBox(
//             width: double.infinity,
//             height: 48,
//             child: ElevatedButton.icon(
//               onPressed: () {
//                 Navigator.pushNamed(context, AppRoutes.faceVerify);
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.white,
//                 foregroundColor: AppColors.appColor,
//                 elevation: 0,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(24),
//                 ),
//               ),
//               icon: const Icon(Icons.timer_outlined, size: 20),
//               label:  Text(
//                 'PUNCH OUT',
//                 style: TextStyle(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w700,
//                   letterSpacing: 0.8,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _PunchedOutCard extends StatelessWidget {
//   const _PunchedOutCard();
//
//   @override
//   Widget build(BuildContext context) {
//     final home = context.watch<HomeProvider>();
//
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
//       decoration: BoxDecoration(
//         color: AppColors.appColor,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Column(
//         children: [
//            Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(Icons.circle, color: Color(0xFF7DFFB3), size: 10),
//               SizedBox(width: 8),
//               Text(
//                 'PUNCHED OUT',
//                 style: TextStyle(
//                   fontSize: 13,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.white,
//                   letterSpacing: 1.1,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 18),
//           Text(
//             home.punchOutClock,
//             style: TextStyle(
//               fontSize: 40,
//               fontWeight: FontWeight.bold,
//               color: Colors.white,
//               letterSpacing: 1,
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Worked ${home.workingDuration}',
//             style: TextStyle(
//               fontSize: 14,
//               fontWeight: FontWeight.w400,
//               color: Colors.white,
//
//             ),
//           ),
//           const SizedBox(height: 16),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
//             decoration: BoxDecoration(
//               color: Colors.white.withValues(alpha: 0.16),
//               borderRadius: BorderRadius.circular(20),
//               border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
//             ),
//             child:  Text(
//               'DAY CLOSED',
//               style: TextStyle(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w700,
//                 color: Colors.black,
//                 letterSpacing: 1.1,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _NotPunchedInCard extends StatelessWidget {
//   const _NotPunchedInCard();
//
//   @override
//   Widget build(BuildContext context) {
//     final home = context.watch<HomeProvider>();
//
//     return Container(
//       decoration: BoxDecoration(
//         color: AppColors.cardWhite,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.06),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           ClipRRect(
//             borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
//             child: Image.asset(
//               home.bannerImage,
//               height: 150,
//               width: double.infinity,
//               fit: BoxFit.cover,
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
//             child: Column(
//               children: [
//                  Text(
//                   'Not Punched In',
//                   style: TextStyle(
//                     fontSize: 18,
//                     fontWeight: FontWeight.bold,
//                     color: AppColors.textDark,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                  Text(
//                   'Please punch in to start your day',
//                   style: TextStyle(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w600,
//                     color: AppColors.textGrey,
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 SizedBox(
//                   width: double.infinity,
//                   height: 48,
//                   child: ElevatedButton.icon(
//                     onPressed: () {
//                       Navigator.pushNamed(context, AppRoutes.faceVerify);
//                     },
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: AppColors.appColor,
//                       foregroundColor: Colors.white,
//                       elevation: 0,
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(10),
//                       ),
//                     ),
//                     icon: const Icon(Icons.fingerprint, size: 22),
//                     label:  Text(
//                       'PUNCH IN',
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w700,
//                         letterSpacing: 0.8,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

class _OnLeaveTodaySection extends StatelessWidget {
  const _OnLeaveTodaySection();

  @override
  Widget build(BuildContext context) {
    final items = context.select<HomeProvider, List<OnLeaveTodayPerson>>(
      (home) => home.onLeaveToday,
    );

    return _SectionCard(
      title: 'On leave today',
      trailing: items.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _HomeStyle.orangeBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF3D2B0)),
              ),
              child: Text(
                '${items.length}',
                style: _HomeStyle.text(
                  10,
                  weight: FontWeight.w800,
                  color: _HomeStyle.orange,
                ),
              ),
            ),
      emptyText: 'No one is on leave today',
      children: items.map((person) {
        return _ItemTile(
          leading: _AvatarCircle(
            name: person.initials,
            imageUrl: person.avatar,
            background: _HomeStyle.orangeBg,
            foreground: _HomeStyle.orange,
          ),
          title: person.name,
          subtitle: Text(
            person.leaveDuration.isEmpty ? 'On leave' : person.leaveDuration,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _HomeStyle.text(11, color: _HomeStyle.subtle),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _HomeStyle.orangeBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _HomeStyle.orange.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              'ON LEAVE',
              style: _HomeStyle.text(
                9,
                weight: FontWeight.w800,
                color: _HomeStyle.orange,
                letterSpacing: 0.4,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _UpcomingHolidaysSection extends StatelessWidget {
  const _UpcomingHolidaysSection();

  @override
  Widget build(BuildContext context) {
    final items = context.select<HomeProvider, List<HomeHoliday>>(
      (home) => home.upcomingHolidays,
    );

    return _SectionCard(
      title: 'Upcoming holidays',
      trailing: items.isEmpty
          ? null
          : Text(
              '${items.length} ${items.length == 1 ? 'holiday' : 'holidays'}',
              style: _HomeStyle.text(11, color: _HomeStyle.subtle),
            ),
      emptyText: 'No upcoming holidays',
      children: items.take(5).map((holiday) {
        return _ItemTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _HomeStyle.mint,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCFE5E1)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  holiday.dayLabel,
                  style: _HomeStyle.text(
                    13,
                    weight: FontWeight.w800,
                    color: AppColors.appColor,
                  ),
                ),
                Text(
                  holiday.monthLabel,
                  style: _HomeStyle.text(
                    8,
                    weight: FontWeight.w800,
                    color: AppColors.appColor,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          title: holiday.name,
          subtitle: Text(
            holiday.displayDate,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _HomeStyle.text(11, color: _HomeStyle.subtle),
          ),
          trailing: const Icon(
            Icons.celebration_outlined,
            size: 16,
            color: AppColors.appColor,
          ),
        );
      }).toList(),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({
    required this.name,
    required this.background,
    required this.foreground,
    this.imageUrl,
  });

  final String name;
  final String? imageUrl;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    return CircleAvatar(
      radius: 16,
      backgroundColor: background,
      backgroundImage: url.startsWith('http') ? NetworkImage(url) : null,
      child: url.startsWith('http')
          ? null
          : Text(
              name,
              style: _HomeStyle.text(
                10,
                weight: FontWeight.w800,
                color: foreground,
              ),
            ),
    );
  }
}

class _LeaveBalancesSection extends StatelessWidget {
  const _LeaveBalancesSection();

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();
    final items = home.leaveBalances;

    final year = items.isNotEmpty ? items.first.year : null;

    return _SectionCard(
      title: 'Leave balances',
      trailing: year == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _HomeStyle.mint,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFCFE5E1)),
              ),
              child: Text(
                'Cycle $year-${(year + 1) % 100}',
                style: _HomeStyle.text(
                  10,
                  weight: FontWeight.w700,
                  color: AppColors.appColor,
                ),
              ),
            ),
      emptyText: 'No leave balance data',
      children: items.take(5).map((b) {
        final code = b.leaveType?.code ?? b.leaveType?.name ?? 'Leave';
        final employeeName =
            b.employee?.user?.name ?? b.employee?.employeeCode ?? '';
        final remaining = b.remainingDays < 0 ? 0 : b.remainingDays;
        final hasBalance = remaining > 0;

        return _ItemTile(
          leading: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: hasBalance
                  ? const Color(0xFF16C79A)
                  : const Color(0xFFD1D5DB),
              shape: BoxShape.circle,
            ),
          ),
          title: employeeName.isEmpty ? code : '$code · $employeeName',
          subtitle: Text(
            b.leaveType?.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _HomeStyle.text(11, color: _HomeStyle.subtle),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: hasBalance ? _HomeStyle.mint : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: hasBalance
                        ? const Color(0xFFCFE5E1)
                        : _HomeStyle.border,
                  ),
                ),
                child: Text(
                  '$remaining left',
                  style: _HomeStyle.text(
                    10,
                    weight: FontWeight.w700,
                    color: hasBalance ? AppColors.appColor : _HomeStyle.muted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 40,
                child: Text(
                  '${b.used ?? 0} used',
                  textAlign: TextAlign.right,
                  style: _HomeStyle.text(10, color: _HomeStyle.subtle),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.emptyText,
    required this.children,
    this.trailing,
  });

  final String title;
  final String emptyText;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: _HomeStyle.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: _HomeStyle.text(14, weight: FontWeight.w700),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                emptyText,
                style: _HomeStyle.text(12, color: _HomeStyle.subtle),
              ),
            )
          else
            ...children,
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.leading,
  });

  final Widget? leading;
  final String title;
  final Widget subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: _HomeStyle.pageBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _HomeStyle.text(12.5, weight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                subtitle,
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

class _RecentLeaveSection extends StatelessWidget {
  const _RecentLeaveSection();

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();
    final items = home.recentLeaves;

    return _SectionCard(
      title: 'Recent leave',
      trailing: items.isEmpty
          ? null
          : Text(
              '${items.length} ${items.length == 1 ? 'request' : 'requests'}',
              style: _HomeStyle.text(11, color: _HomeStyle.subtle),
            ),
      emptyText: 'No leave requests yet',
      children: items.take(5).map((leave) {
        final who = leave.employeeName.isNotEmpty
            ? leave.employeeName
            : leave.typeName;
        return _ItemTile(
          title: who,
          subtitle: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 11,
                color: _HomeStyle.subtle,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${LeaveModel.apiDate(leave.startDate)} → '
                  '${LeaveModel.apiDate(leave.endDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _HomeStyle.text(11, color: _HomeStyle.subtle),
                ),
              ),
            ],
          ),
          trailing: _LeaveStatusPill(status: leave.status),
        );
      }).toList(),
    );
  }
}

class _LeaveStatusPill extends StatelessWidget {
  const _LeaveStatusPill({required this.status});

  final LeaveRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (status) {
      LeaveRequestStatus.approved => (
        'APPROVED',
        const Color(0xFF16A37F),
        const Color(0xFFE7F7F1),
      ),
      LeaveRequestStatus.rejected => (
        'REJECTED',
        const Color(0xFFE5484D),
        const Color(0xFFFDECEC),
      ),
      LeaveRequestStatus.cancelled => (
        'CANCELLED',
        const Color(0xFFF08A24),
        const Color(0xFFFFF3E6),
      ),
      LeaveRequestStatus.pending => (
        'PENDING',
        const Color(0xFF3B82F6),
        const Color(0xFFEAF2FE),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: _HomeStyle.text(
              9,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

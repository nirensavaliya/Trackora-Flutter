import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/Report/Report_View.dart';
import 'package:trackora/screens/attendance/attendance_screen.dart';

import '../../core/constants/app_images.dart';
import '../../app/routes.dart';
import '../home/home_screen.dart';
import '../more/app_drawer.dart';
import '../approvals/providers/approval_provider.dart';
import '../notifications/providers/notification_provider.dart';
import '../tasks/tasks_screen.dart';

class BottomBarScreen extends StatefulWidget {
  const BottomBarScreen({super.key});

  static final scaffoldKey = GlobalKey<ScaffoldState>();

  static void openDrawer() {
    scaffoldKey.currentState?.openDrawer();
  }

  @override
  State<BottomBarScreen> createState() => _BottomBarScreenState();
}

class _BottomBarScreenState extends State<BottomBarScreen>
    with WidgetsBindingObserver {
  int index = 0;
  ApprovalProvider? _approvals;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationProvider>().load();
      context.read<ApprovalProvider>().startCountPolling();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _approvals = context.read<ApprovalProvider>();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final approvals = _approvals;
    if (approvals == null) return;
    if (state == AppLifecycleState.resumed) {
      approvals.startCountPolling();
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      approvals.stopCountPolling();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _approvals?.stopCountPolling();
    super.dispose();
  }

  final pages = [
    const HomeScreen(),
    const AttendanceScreen(),
    const ReportView(),
    const TasksScreen(),
  ];

  void _onTabTap(int i) {
    if (i == 3) {
      BottomBarScreen.openDrawer();
      return;
    }
    setState(() => index = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: BottomBarScreen.scaffoldKey,
      backgroundColor: const Color(0xFFF7F9F9),
      appBar: const _HomeHeader(),
      // drawer: const AppDrawer(),
      drawer: AppDrawer(
        onChildScreenClosed: () {
          setState(() {
            index = 0;
          });
        },
      ),
      body: IndexedStack(
        index: index,
        children: pages,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF143F3B), Color(0xFF1E8F84)],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x331B6B63),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                _DockItem(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  selected: index == 0,
                  onTap: () => _onTabTap(0),
                ),
                _DockItem(
                  label: 'Attendance',
                  icon: Icons.people_outline,
                  activeIcon: Icons.people_rounded,
                  selected: index == 1,
                  onTap: () => _onTabTap(1),
                ),
                _DockItem(
                  label: 'Report',
                  icon: Icons.assignment_outlined,
                  activeIcon: Icons.assignment_rounded,
                  selected: index == 2,
                  onTap: () => _onTabTap(2),
                ),
                _DockItem(
                  label: 'More',
                  icon: Icons.menu,
                  activeIcon: Icons.menu_rounded,
                  selected: false,
                  onTap: () => _onTabTap(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFF1B6B63) : Colors.white;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 12 : 8,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(selected ? activeIcon : icon, size: 22, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: selected ? 'Inter_SemiBold' : 'Inter_Regular',
                    fontSize: 11,
                    color: color,
                  ),
                ),
              ],
            ),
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
      }) =>
      GoogleFonts.manrope(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );
}


class _HomeHeader extends StatelessWidget implements PreferredSizeWidget {
  const _HomeHeader();

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationProvider>().unreadCount;
    final approvalCount = context.watch<ApprovalProvider>().inboxCount;
    final showDot = unread > 0 || approvalCount > 0;
    final darkTeal = Color.lerp(AppColors.appColor, Colors.black, 0.35)!;

    return AppBar(
      // body jaisa hi color, taaki header alag block na lage
      backgroundColor: AppColors.scaffoldBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      toolbarHeight: preferredSize.height,
      titleSpacing: 16,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      // soft shades wala background
      flexibleSpace: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFDDF3EE), Color(0xFFF4FAF9)],
                ),
              ),
            ),
            Positioned(
              top: -60,
              right: -30,
              child: _shade(170, AppColors.appColor, 0.22),
            ),
            Positioned(
              top: -50,
              left: 110,
              child: _shade(140, const Color(0xFF7C6FD6), 0.14),
            ),
            Positioned(
              bottom: -70,
              left: -40,
              child: _shade(150, const Color(0xFF34C3A6), 0.20),
            ),
            Positioned(
              bottom: -60,
              right: 70,
              child: _shade(120, const Color(0xFFF59E6B), 0.14),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.scaffoldBg.withValues(alpha: 0),
                    AppColors.scaffoldBg,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      title: Row(
        children: [
          Card(
            elevation: 4,
             shape: RoundedRectangleBorder(
               borderRadius: BorderRadius.circular(14)
             ),
            child: Container(
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.mint, AppColors.mint],
                ),
              ),
              child: Image.asset(AppImages.splashLogo, fit: BoxFit.contain,scale: 3,),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trackora',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _HomeStyle.text(19, weight: FontWeight.w800),
                ),
                const SizedBox(height: 1),
                Text(
                  'Workforce Overview',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _HomeStyle.text(12, color: _HomeStyle.subtle),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        _actionButton(
            icon: Icons.notifications_none_rounded,
            showBadge: showDot,
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.notifications);
            },
          ),
        const SizedBox(width: 10),
        _actionButton(
          icon: Icons.menu_rounded,
          onTap: BottomBarScreen.openDrawer,
        ),
        const SizedBox(width: 16),
      ],
    );
  }

  // kinaron par fade hota hua gola
  Widget _shade(double size, Color color, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required VoidCallback onTap,
    bool showBadge = false,
  }) {
    return Center(
      child: Card(
        child: Material(
          elevation: 4,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: _HomeStyle.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 42,
              height: 42,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: AppColors.appColor, size: 22),
                  if (showBadge)
                    Positioned(
                      right: 11,
                      top: 9,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
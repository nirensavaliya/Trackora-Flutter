// lib/screens/attendance/widgets/manager_attendance_view.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/attendance/widgets/muster_view.dart';
import 'package:trackora/screens/attendance/widgets/roster_view.dart';

import 'attendance_request_view.dart';

/// HR / Admin ke liye: Muster | Roster | Requests
class ManagerAttendanceView extends StatefulWidget {
  const ManagerAttendanceView({super.key, this.header, this.onRefresh});

  final Widget? header;
  final Future<void> Function()? onRefresh;

  @override
  State<ManagerAttendanceView> createState() => _ManagerAttendanceViewState();
}

class _ManagerAttendanceViewState extends State<ManagerAttendanceView> {
  static const _tabs = ['Muster', 'Roster', 'Requests'];

  int _index = 0;
  final Set<int> _opened = {0}; // tab khulne par hi API call hogi

  TextStyle _text(double size, FontWeight weight, Color color) =>
      GoogleFonts.manrope(fontSize: size, fontWeight: weight, color: color);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Attendance',
                  style:
                  _text(24, FontWeight.w800, const Color(0xFF1F2A30))),
              Text('Muster, roster and requests for the team.',
                  style:
                  _text(12, FontWeight.w500, const Color(0xFF6B7280))),
              const SizedBox(height: 12),
              _tabBar(),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _index,
            children: [
              MusterView(header: widget.header, onRefresh: widget.onRefresh),
              _opened.contains(1) ? const RosterView() : const SizedBox(),
              _opened.contains(2) ? const RequestsView() : const SizedBox(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFE8EEED)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _index = i;
                  _opened.add(i);
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                    _index == i ? AppColors.appColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    _tabs[i],
                    style: _text(13, FontWeight.w700,
                        _index == i ? Colors.white : const Color(0xFF1F2A30)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
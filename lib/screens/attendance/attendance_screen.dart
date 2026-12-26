import 'package:flutter/material.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/attendance/widgets/my_attendance_view.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.pageBg,
      body: MyAttendanceView(),
    );
  }
}

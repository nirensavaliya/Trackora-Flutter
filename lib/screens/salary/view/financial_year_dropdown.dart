import 'package:flutter/material.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/screens/salary/providers/salary_provider.dart';

class FinancialYearDropdown extends StatelessWidget {
  const FinancialYearDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String>? onChanged;

  static String label(String fy) {
    final start = int.tryParse(fy.split('-').first);
    if (start == null) return fy;
    return 'Apr $start – Mar ${start + 1}';
  }

  List<String> _years() {
    final current = SalaryProvider.currentFinancialYear();
    final start = int.parse(current.substring(0, 4));
    final years = [
      for (var y = start; y >= start - 2; y--)
        '$y-${((y + 1) % 100).toString().padLeft(2, '0')}',
    ];
    if (!years.contains(value)) years.insert(0, value);
    return years;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          style: TextStyle(
            fontFamily: FontFamily.interFor(FontWeight.w500),
            fontSize: 13,
            color: AppColors.title,
          ),
          items: [
            for (final fy in _years())
              DropdownMenuItem(value: fy, child: Text(label(fy))),
          ],
          onChanged: onChanged == null
              ? null
              : (fy) {
                  if (fy != null && fy != value) onChanged!(fy);
                },
        ),
      ),
    );
  }
}

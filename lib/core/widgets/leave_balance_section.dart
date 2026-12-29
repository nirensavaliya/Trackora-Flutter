import 'package:flutter/material.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/data/models/leave_balance_model.dart';

class LeaveBalanceSection extends StatelessWidget {
  const LeaveBalanceSection({super.key, required this.balances});

  final List<LeaveBalance> balances;

  static const _colors = [
    Color(0xFF008F7E),
    Color(0xFF776DCB),
    Color(0xFFF38E55),
    Color(0xFF0288C7),
    Color(0xFFE84C72),
  ];

  @override
  Widget build(BuildContext context) {
    if (balances.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < balances.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            RepaintBoundary(
              child: _BalanceCard(
                balance: balances[i],
                color: _colors[i % _colors.length],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.color});

  final LeaveBalance balance;
  final Color color;

  // 11.0 -> "11", 1.5 -> "1.5"
  String _fmt(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  @override
  Widget build(BuildContext context) {
    final progress = balance.entitled > 0
        ? (balance.remainingDays / balance.entitled).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Container(
      width: 156,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EEED)),
      ),
      child: Column(
        children: [
          Container(height: 4, color: color),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        balance.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsBold,
                          fontSize: 12,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      balance.code,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 10,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 82,
                  height: 82,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 8,
                        color: color,
                        backgroundColor: const Color(0xFFE8EEED),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _fmt(balance.remainingDays),
                            style: const TextStyle(
                              fontFamily: FontFamily.poppinsBold,
                              fontSize: 18,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const Text(
                            'days left',
                            style: TextStyle(
                              fontFamily: FontFamily.poppinsRegular,
                              fontSize: 9,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _line('Used', balance.used ?? 0.0),
                const SizedBox(height: 4),
                _line('Annual', balance.entitled),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(String label, num value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 11,
            color: Color(0xFF64748B),
          ),
        ),
        Text(
          _fmt(value),
          style: const TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 11,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}

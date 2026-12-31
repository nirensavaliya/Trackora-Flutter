import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/screens/shift/provider/shift_pattern_provider.dart';
import 'package:trackora/screens/shift/provider/shift_provider.dart';
import 'package:trackora/screens/shift/shift_detail_view.dart';
import 'package:trackora/screens/shift/shift_form_screen.dart';
import 'package:trackora/screens/shift/shift_pattern_form.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/shift_model.dart';
import 'package:trackora/core/constants/App_Font.dart';

import '../../data/models/shift_pattern_model.dart';

class ShiftView extends StatefulWidget {
  const ShiftView({super.key});

  @override
  State<ShiftView> createState() => _ShiftViewState();
}

class _ShiftViewState extends State<ShiftView>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {}); // hides the button on Shift Pattern tab
      });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ShiftProvider>();
      provider.search('');
      provider.setFilter(ShiftFilter.all);
      provider.load();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm([Shift? shift]) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final provider = context.read<ShiftProvider>();
    provider.initForm(shift);

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ShiftFormScreen(
          provider: provider,
          isEdit: shift != null,
        ),
      ),
    );

    if (!mounted) return;

    if (saved == true) {
      Fluttertoast.showToast(
        msg: shift == null ? 'Shift added' : 'Shift updated',
        backgroundColor: AppColors.appColor,
        textColor: Colors.white,
      );

      await provider.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(title: 'Shifts', showAction: false, onTap: () {}),
      floatingActionButton: _tabController.index != 0
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'New shift',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 14,
                ),
              ),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: AppColors.textGrey.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [_tabPill('Shift', 0), _tabPill('Shift Pattern', 1)],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildShiftTab(provider),
                const ShiftPatternTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabPill(String title, int index) {
    final selected = _tabController.index == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          _tabController.animateTo(index);
          setState(() {});
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.appColor : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 13,
              color: selected ? Colors.white : AppColors.textGrey,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShiftTab(ShiftProvider provider) {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 10),
              child: TextField(
                controller: _searchController,
                onChanged: provider.search,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsMedium,
                  fontSize: 14,
                  color: Color(0xFF1F2A30),
                ),
                decoration: InputDecoration(
                  hintText: 'Search shifts or codes',
                  hintStyle: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 14,
                    color: AppColors.textGrey,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  enabledBorder: _border(
                    AppColors.textGrey.withValues(alpha: 0.20),
                  ),
                  focusedBorder: _border(AppColors.appColor),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(15, 0, 15, 10),
              child: Row(
                children: [
                  for (final f in ShiftFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _chip(provider, f),
                    ),
                ],
              ),
            ),
            Expanded(child: _buildList(provider)),
          ],
        ),
        if (provider.isLoading) const AppLoaderOverlay(),
      ],
    );
  }



  Widget _chip(ShiftProvider provider, ShiftFilter f) {
    final selected = provider.filter == f;
    return ChoiceChip(
      label: Text(f.label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.appColor,
      backgroundColor: Colors.white,
      shape: const StadiumBorder(),
      side: BorderSide(
        color: selected
            ? AppColors.appColor
            : AppColors.textGrey.withValues(alpha: 0.25),
      ),
      labelStyle: TextStyle(
        fontFamily: FontFamily.poppinsSemiBold,
        fontSize: 12,
        color: selected ? Colors.white : const Color(0xFF1F2A30),
      ),
      onSelected: (_) => provider.setFilter(f),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  Widget _buildList(ShiftProvider provider) {
    final items = provider.items;

    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: provider.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(15, 0, 15, 90),
        children: [
          if (provider.error != null) ...[
            const SizedBox(height: 30),
            Text(
              provider.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 13,
                color: AppColors.danger,
              ),
            ),
            TextButton(
              onPressed: provider.load,
              child: const Text(
                'Retry',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  color: AppColors.appColor,
                ),
              ),
            ),
          ] else if (items.isEmpty && !provider.isLoading) ...[
            const SizedBox(height: 60),
            const Text(
              'No shifts found',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 14,
                color: AppColors.textGrey,
              ),
            ),
          ],
          for (final shift in items)
            _ShiftCard(shift: shift, onEdit: () => _openDetail(shift)),
        ],
      ),
    );
  }
  // 2. Add this method next to _openForm
  void _openDetail(Shift shift) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShiftDetailView(
          shift: shift,
          provider: context.read<ShiftProvider>(),
          onEdit: _openForm,
        ),
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.shift, required this.onEdit});

  final Shift shift;
  final VoidCallback onEdit;

  /// "22:00" -> 1320
  int _minutes(String value) {
    final parts = value.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return hour * 60 + minute;
  }

  String _hours(int minutes) => '${minutes ~/ 60}h ${minutes % 60}m';

  @override
  Widget build(BuildContext context) {
    final startMinutes = _minutes(shift.startTime);
    var endMinutes = _minutes(shift.endTime);

    final crossesMidnight = shift.isNightShift || endMinutes <= startMinutes;
    if (crossesMidnight) endMinutes += 24 * 60;

    // API ka 24-hour time seedha dikhate hain (AM/PM nahi).
    final timing =
        '${shift.startTime} – ${shift.endTime}'
        '${shift.isNightShift ? ' (night shift)' : ''}';

    final isFixed = shift.shiftType == 'FIXED';
    final effectiveMinutes = isFixed
        ? (endMinutes - startMinutes - shift.breakMinutes).clamp(0, 24 * 60)
        : (shift.fullDayMinHours * 60).round();

    final (typeLabel, typeColor) = switch (shift.shiftType) {
      'FLEXI' => ('Flexi', Colors.deepOrange),
      'AUTO' => ('Auto', Colors.blue),
      _ => ('Fixed', AppColors.appColor),
    };

    final colourValue = int.tryParse(
      'FF${shift.colour.replaceFirst('#', '')}',
      radix: 16,
    );
    final shiftColour = colourValue == null
        ? AppColors.appColor
        : Color(colourValue);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF3FB),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFC9DCEC)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Colour, name and badges
                Row(
                  children: [
                    CircleAvatar(radius: 5, backgroundColor: shiftColour),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        shift.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsBold,
                          fontSize: 15,
                          color: Color(0xFF1F2A30),
                        ),
                      ),
                    ),
                    _badge(typeLabel, typeColor),
                    if (shift.isDefault) ...[
                      const SizedBox(width: 8),
                      _badge('Default', const Color(0xFF28659A)),
                    ],
                    if (!shift.isActive) ...[
                      const SizedBox(width: 8),
                      _badge('Inactive', AppColors.danger),
                    ],
                  ],
                ),

                const SizedBox(height: 5),

                // Code, type and timing
                Text(
                  '${shift.code} · $typeLabel · $timing',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 11,
                    color: Color(0xFF53616D),
                  ),
                ),

                const SizedBox(height: 7),

                // Employee count and hours
                Row(
                  children: [
                    Text(
                      '${shift.assignedCount} employees',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 11,
                        color: Color(0xFF53616D),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      isFixed ? 'Effective: ' : 'Full day: ',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 11,
                        color: Color(0xFF53616D),
                      ),
                    ),
                    Text(
                      _hours(effectiveMinutes),
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 11,
                        color: Color(0xFF34434E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 10,
          color: color,
        ),
      ),
    );
  }
}

class ShiftPatternTab extends StatelessWidget {
  const ShiftPatternTab({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ShiftPatternProvider()..load(),
    child: const _PatternList(),
  );
}

class _PatternList extends StatelessWidget {
  const _PatternList();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShiftPatternProvider>();
    const filters = {
      'All': null,
      'Weekly': 'WEEKLY',
      'Monthly': 'MONTHLY',
      'Custom': 'CUSTOM',
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newPattern',
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New pattern'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ShiftPatternForm(
              provider: provider,
              shifts: context.read<ShiftProvider>().allShifts,
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 90),
              children: [
                TextFormField(
                  initialValue: provider.query,
                  onChanged: provider.search,
                  decoration: InputDecoration(
                    hintText: 'Search shift patterns',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in filters.entries)
                      ChoiceChip(
                        label: Text(f.key),
                        selected: provider.type == f.value,
                        onSelected: (_) => provider.setType(f.value),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (provider.error != null) ...[
                  Text(provider.error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: provider.load,
                    child: const Text('Retry'),
                  ),
                ] else if (!provider.isLoading && provider.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 50),
                    child: Text(
                      'No shift patterns found',
                      textAlign: TextAlign.center,
                      style: _muted,
                    ),
                  ),
                for (final p in provider.items)
                  Card(
                    color: const Color(0xFFEAF3FB),
                    child: ListTile(
                      title: Text(p.name, style: _bold),
                      subtitle: Text(
                        '${p.cadence}\n${p.employeeCount} employees · ${p.blockLabel}',
                        style: _muted,
                      ),
                      isThreeLine: true,
                      trailing: Text(p.typeLabel, style: _muted),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _PatternDetail(
                            pattern: p,
                            shifts: context.read<ShiftProvider>().allShifts,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }
}

class _PatternDetail extends StatelessWidget {
  const _PatternDetail({required this.pattern, required this.shifts});

  final ShiftPattern pattern;
  final List<Shift> shifts;

  String _shift(String? id) {
    if (id == null) return 'No shift';
    for (final s in shifts) {
      if (s.id == id) return '${s.code} · ${s.startTime}–${s.endTime}';
    }
    return 'Unknown shift';
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label, style: _muted)),
        Text(value, style: _bold),
      ],
    ),
  );

  Widget _card(List<Widget> children) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.scaffoldBg,
    appBar: AppBar(title: Text(pattern.name)),
    body: ListView(
      padding: const EdgeInsets.all(15),
      children: [
        _card([
          _row('Status', pattern.isActive ? 'Active' : 'Inactive'),
          _row('Pattern type', pattern.typeLabel),
          _row('Rotation cadence', pattern.cadence),
          _row('Configured blocks', pattern.blockLabel),
          _row('Applicable employees', '${pattern.employeeCount}'),
          if (pattern.description.isNotEmpty)
            Text(pattern.description, style: _muted),
        ]),
        for (final block in pattern.blocks)
          _card([
            Text(
              '${pattern.changeMode == 'EVERY_N_WEEKS' ? 'Block' : 'Week'} ${block.week}',
              style: _bold,
            ),
            for (final d in kWeekDays.entries)
              _row(d.value, _shift(block.days[d.key])),
          ]),
      ],
    ),
  );
}
const _muted = TextStyle(
  fontFamily: FontFamily.poppinsRegular,
  fontSize: 12,
  color: AppColors.textGrey,
);
const _bold = TextStyle(
  fontFamily: FontFamily.poppinsSemiBold,
  fontSize: 14,
  color: Color(0xFF1F2A30),
);

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/screens/shift/provider/shift_pattern_provider.dart';
import 'package:trackora/screens/shift/provider/shift_provider.dart';
import 'package:trackora/screens/shift/shift_detail_view.dart';
import 'package:trackora/screens/shift/shift_form_screen.dart';
import 'package:trackora/screens/shift/shift_pattern_detail_screen.dart';
import 'package:trackora/screens/shift/shift_pattern_form.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/shift_model.dart';
import 'package:trackora/core/constants/App_Font.dart';

import '../../core/widgets/common_textfild.dart';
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

    _tabController = TabController(length: 2, vsync: this);

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {});
      }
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

  Future<void> _openForm([Shift? shift, String type = 'FIXED']) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final provider = context.read<ShiftProvider>();
    provider.initForm(shift, type);

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ShiftFormScreen(provider: provider, isEdit: shift != null),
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
          : Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Direct tap: Fixed shift
          FloatingActionButton.extended(
            heroTag: 'newShift',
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
          // Side option: Flexi / Auto
          PopupMenuButton<String>(
            tooltip: 'Other shift types',
            color: Colors.white,
            onSelected: (type) => _openForm(null, type),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'FLEXI', child: Text('Flexi shift')),
              PopupMenuItem(value: 'AUTO', child: Text('Auto shift')),
            ],
            child: const Material(
              color: AppColors.appColor,
              elevation: 6,
              shape: CircleBorder(),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Tab bar container
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 8, 15, 0),
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFE5ECEB), width: 0.8),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorSize: TabBarIndicatorSize.label,
                indicatorColor: AppColors.appColor,
                indicatorWeight: 3,
                indicatorPadding: const EdgeInsets.symmetric(horizontal: 5),
                dividerColor: Colors.transparent,
                labelColor: AppColors.appColor,
                unselectedLabelColor: const Color(0xFF687477),
                labelStyle: const TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  fontSize: 13,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: FontFamily.poppinsMedium,
                  fontSize: 13,
                ),
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                splashFactory: NoSplash.splashFactory,
                tabs: const [
                  Tab(text: 'Shift'),
                  Tab(text: 'Shift Pattern'),
                ],
              ),
            ),
          ),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildShiftTab(provider), const ShiftPatternTab()],
            ),
          ),
        ],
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
              child: CommonTextField(
                controller: _searchController,
                hintText: 'Search shifts or codes',
                fontSize: 14,
                borderRadius: 14,
                textInputAction: TextInputAction.search,
                prefix: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textGrey,
                  size: 21,
                ),
                onChanged: provider.search,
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      child: ChoiceChip(
        label: Text(f.label),
        selected: selected,
        showCheckmark: false,
        backgroundColor: Colors.white,
        selectedColor: AppColors.appColor,
        elevation: 0,
        pressElevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: selected ? AppColors.appColor : const Color(0xFFDCE5E4),
            width: 1,
          ),
        ),
        labelStyle: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 11.5,
          color: selected ? Colors.white : const Color(0xFF53616D),
        ),
        onSelected: (isSelected) {
          FocusManager.instance.primaryFocus?.unfocus();
          provider.setFilter(f);
        },
      ),
    );
  }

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
    final TextEditingController searchController = TextEditingController();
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
        label: const Text(
          'New pattern',
          style: TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            fontSize: 14,
          ),
        ),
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
            color: AppColors.appColor,
            onRefresh: provider.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 90),
              children: [
                // Search bar - same as Shift tab
                CommonTextField(
                  controller: searchController,
                  hintText: 'Search shift patterns',
                  fontSize: 14,
                  borderRadius: 14,
                  textInputAction: TextInputAction.search,
                  prefix: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textGrey,
                    size: 21,
                  ),
                  onChanged: provider.search,
                ),

                const SizedBox(height: 12),

                // Filter pills - same as Shift tab
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in filters.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _patternFilterChip(provider, f.key, f.value),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Error / empty state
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
                ] else if (!provider.isLoading && provider.items.isEmpty) ...[
                  const SizedBox(height: 60),
                  const Text(
                    'No shift patterns found',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      fontSize: 14,
                      color: AppColors.textGrey,
                    ),
                  ),
                ],

                // Pattern cards
                for (final p in provider.items)
                  _ShiftPatternCard(
                    pattern: p,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ShiftPatternDetailScreen(
                          pattern: p,
                          shifts: context.read<ShiftProvider>().allShifts,
                          provider: provider,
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

  Widget _patternFilterChip(
    ShiftPatternProvider provider,
    String label,
    String? value,
  ) {
    final selected = provider.type == value;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        backgroundColor: Colors.white,
        selectedColor: AppColors.appColor,
        elevation: 0,
        pressElevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: selected ? AppColors.appColor : const Color(0xFFDCE5E4),
            width: 1,
          ),
        ),
        labelStyle: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 11.5,
          color: selected ? Colors.white : const Color(0xFF53616D),
        ),
        onSelected: (isSelected) {
          FocusManager.instance.primaryFocus?.unfocus();
          provider.setType(value);
        },
      ),
    );
  }
}

class _ShiftPatternCard extends StatelessWidget {
  const _ShiftPatternCard({required this.pattern, required this.onTap});

  final ShiftPattern pattern;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typeColor = switch (pattern.typeLabel.toUpperCase()) {
      'WEEKLY' => AppColors.appColor,
      'MONTHLY' => AppColors.appColor,
      'CUSTOM' => AppColors.appColor,
      _ => AppColors.appColor,
    };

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
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pattern name and badges
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        pattern.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsBold,
                          fontSize: 15,
                          color: Color(0xFF1F2A30),
                        ),
                      ),
                    ),

                    _patternBadge(pattern.typeLabel, typeColor),
                  ],
                ),

                const SizedBox(height: 6),

                // Pattern cadence
                Text(
                  pattern.cadence,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 11,
                    color: Color(0xFF53616D),
                  ),
                ),

                const SizedBox(height: 8),

                // Employee count and configured blocks
                Row(
                  children: [
                    const Icon(
                      Icons.people_outline_rounded,
                      size: 14,
                      color: Color(0xFF53616D),
                    ),

                    const SizedBox(width: 4),

                    Text(
                      '${pattern.employeeCount} employees',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 11,
                        color: Color(0xFF53616D),
                      ),
                    ),

                    const Spacer(),

                    Text(
                      'Blocks: ',
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 11,
                        color: Color(0xFF53616D),
                      ),
                    ),

                    Text(
                      pattern.blockLabel,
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

  Widget _patternBadge(String text, Color color) {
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

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/data/models/attendance_request_model.dart';
import 'package:trackora/screens/attendance/Provider/attendace_request_provider.dart';
import 'package:trackora/screens/attendance/widgets/overtime_request_dialog.dart';

class OvertimeRequestsPane extends StatefulWidget {
  const OvertimeRequestsPane({super.key});

  @override
  State<OvertimeRequestsPane> createState() => _OvertimeRequestsPaneState();
}

class _OvertimeRequestsPaneState extends State<OvertimeRequestsPane> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  static const _statuses = [
    ('', 'All statuses'),
    ('PENDING', 'Pending'),
    ('APPROVED', 'Approved'),
    ('REJECTED', 'Rejected'),
    ('CANCELLED', 'Cancelled'),
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<AttendanceRequestProvider>();
      _search.text = provider.overtimeSearch;
      provider.loadOvertime();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels < _scroll.position.maxScrollExtent - 240) {
      return;
    }
    context.read<AttendanceRequestProvider>().loadOvertime(refresh: false);
  }

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.title,
  }) => TextStyle(
    fontFamily: FontFamily.interFor(
      weight.value >= FontWeight.w700.value ? FontWeight.w600 : weight,
    ),
    fontSize: size,
    color: color,
  );

  String _two(int n) => n.toString().padLeft(2, '0');

  String _apiDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  String _showDate(String? value) {
    if (value == null || value.isEmpty) return 'dd/mm/yyyy';
    final parts = value.split('-');
    if (parts.length != 3) return value;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  String _day(DateTime? value) {
    if (value == null) return '—';
    final local = value.toLocal();
    return '${local.year}-${_two(local.month)}-${_two(local.day)}';
  }

  String _otDuration(String? from, String? to) {
    if (from == null || to == null || from.isEmpty || to.isEmpty) return '—';
    final start = from.split(':');
    final end = to.split(':');
    if (start.length < 2 || end.length < 2) return '—';
    final startMin =
        (int.tryParse(start[0]) ?? 0) * 60 + (int.tryParse(start[1]) ?? 0);
    final endMin =
        (int.tryParse(end[0]) ?? 0) * 60 + (int.tryParse(end[1]) ?? 0);
    var diff = endMin - startMin;
    if (diff <= 0) diff += 1440;
    return '${diff ~/ 60}h ${(diff % 60).toString().padLeft(2, '0')}m';
  }

  void _toast(String message) {
    Fluttertoast.showToast(msg: message);
  }

  Future<void> _request() async {
    final sent = await showOvertimeRequestDialog(context);
    if (sent == true && mounted) _toast('Request sent for approval');
  }

  Future<void> _export() async {
    final message = await context
        .read<AttendanceRequestProvider>()
        .exportOvertime();
    if (!mounted || message == null) return;
    _toast(message);
  }

  Future<void> _pickDate({required bool from}) async {
    final provider = context.read<AttendanceRequestProvider>();
    final current = from ? provider.overtimeFrom : provider.overtimeTo;
    final initial = DateTime.tryParse(current ?? '') ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 1),
    );
    if (picked == null || !mounted) return;
    await provider.setOvertimeFilters(
      from: from ? _apiDate(picked) : null,
      to: from ? null : _apiDate(picked),
    );
  }

  Future<void> _cancel(AttendanceRequest item) async {
    final error = await context.read<AttendanceRequestProvider>().cancel(
      item.id,
    );
    if (!mounted) return;
    _toast(error ?? 'Request cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceRequestProvider>();
    final items = provider.overtimeItems;

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: _filters(provider),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.appColor,
                onRefresh: () => provider.loadOvertime(),
                child: ListView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                  children: [
                    if (provider.overtimeError != null)
                      _message(
                        provider.overtimeError!,
                        action: 'Retry',
                        onTap: () => provider.loadOvertime(),
                      )
                    else if (items.isEmpty && !provider.overtimeLoading)
                      _message(
                        provider.overtimeHasFilters
                            ? 'No requests match.'
                            : 'No requests yet.',
                      ),
                    for (final item in items) _card(item, provider),
                    if (provider.overtimeLoadingMore)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else if (provider.overtimeHasMore)
                      Center(
                        child: TextButton(
                          onPressed: () =>
                              provider.loadOvertime(refresh: false),
                          child: const Text('Load more'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (provider.overtimeLoading || provider.overtimeExporting)
          const AppLoaderOverlay(),
      ],
    );
  }

  Widget _filters(AttendanceRequestProvider provider) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          TextField(
            controller: _search,
            onChanged: (value) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 400), () {
                if (!mounted) return;
                context.read<AttendanceRequestProvider>().setOvertimeFilters(
                  search: value,
                );
              });
            },
            style: _text(13),
            decoration: _fieldDecoration(
              'Search reason',
              prefix: const Icon(Icons.search, size: 18),
              suffix: provider.overtimeSearch.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        _search.clear();
                        provider.setOvertimeFilters(search: '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey(provider.overtimeStatus),
                  initialValue: provider.overtimeStatus,
                  isExpanded: true,
                  decoration: _fieldDecoration(''),
                  items: [
                    for (final status in _statuses)
                      DropdownMenuItem(
                        value: status.$1,
                        child: Text(status.$2, style: _text(13)),
                      ),
                  ],
                  onChanged: (value) {
                    provider.setOvertimeFilters(status: value ?? '');
                  },
                ),
              ),
              const SizedBox(width: 8),
              _iconButton(
                icon: Icons.download_rounded,
                tooltip: 'Export Excel',
                onTap: provider.overtimeExporting ? null : _export,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _dateField(
                  label: _showDate(provider.overtimeFrom),
                  filled: provider.overtimeFrom != null,
                  onTap: () => _pickDate(from: true),
                  onClear: provider.overtimeFrom == null
                      ? null
                      : () => provider.setOvertimeFilters(clearFrom: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dateField(
                  label: _showDate(provider.overtimeTo),
                  filled: provider.overtimeTo != null,
                  onTap: () => _pickDate(from: false),
                  onClear: provider.overtimeTo == null
                      ? null
                      : () => provider.setOvertimeFilters(clearTo: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (provider.overtimeHasFilters)
                TextButton(
                  onPressed: () {
                    _search.clear();
                    provider.setOvertimeFilters(clearAll: true);
                  },
                  child: const Text('Clear'),
                ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _request,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Request overtime'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(
    String hint, {
    Widget? prefix,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: prefix,
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF7F9F9),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: AppColors.appColor),
          ),
        ),
      ),
    );
  }

  Widget _dateField({
    required String label,
    required bool filled,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _fieldDecoration(
          '',
          suffix: onClear == null
              ? const Icon(Icons.calendar_today_outlined, size: 16)
              : IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: onClear,
                ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _text(13, color: filled ? AppColors.title : AppColors.muted),
        ),
      ),
    );
  }

  Widget _message(String text, {String? action, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: _text(13, color: AppColors.muted),
          ),
          if (action != null) TextButton(onPressed: onTap, child: Text(action)),
        ],
      ),
    );
  }

  ({Color color, Color bg}) _statusTone(String status) {
    switch (status) {
      case 'APPROVED':
        return (color: const Color(0xFF16A37F), bg: const Color(0xFFE7F7F1));
      case 'REJECTED':
      case 'CANCELLED':
        return (color: const Color(0xFFDC2626), bg: const Color(0xFFFDECEC));
      case 'PENDING':
        return (color: const Color(0xFFD97706), bg: const Color(0xFFFFF4E0));
      default:
        return (color: AppColors.muted, bg: const Color(0xFFF3F4F6));
    }
  }

  Widget _card(AttendanceRequest item, AttendanceRequestProvider provider) {
    final pending = item.status == 'PENDING';
    final cancelling = provider.cancellingId == item.id;
    final tone = _statusTone(item.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B6B63).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.more_time_rounded,
                    color: AppColors.appColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.date,
                        style: _text(15, weight: FontWeight.w800),
                      ),
                      Text(
                        'Requested ${_day(item.createdAt)}',
                        style: _text(11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tone.bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.status,
                    style: _text(
                      10,
                      weight: FontWeight.w800,
                      color: tone.color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _meta(
                        'In / out',
                        '${item.fromTime ?? '—'} – ${item.toTime ?? '—'}',
                      ),
                    ),
                    Expanded(
                      child: _meta(
                        'Requested OT',
                        _otDuration(item.fromTime, item.toTime),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.reason,
                    style: _text(13, weight: FontWeight.w500),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.decidedAt == null
                        ? 'Last action  —'
                        : 'Last action  ${_day(item.decidedAt)}'
                              '${item.decisionComment == null || item.decisionComment!.isEmpty ? '' : ' · ${item.decisionComment}'}',
                    style: _text(11, color: AppColors.muted),
                  ),
                ),
                if (pending) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: cancelling
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 1.8),
                          )
                        : OutlinedButton(
                            onPressed: () => _cancel(item),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFD32F2F),
                              side: const BorderSide(color: Color(0xFFF0C2C2)),
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            child: const Text('Cancel'),
                          ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _text(11, color: AppColors.muted)),
        const SizedBox(height: 2),
        Text(value, style: _text(13, weight: FontWeight.w700)),
      ],
    );
  }
}

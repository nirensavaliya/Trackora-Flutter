import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/screens/helpdesk/widgets/ticket_comments.dart';
import 'package:trackora/screens/helpdesk/widgets/ticket_respond.dart';

import '../../core/constants/app_colors.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/app_loader.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../data/models/helpdesk_category.dart';
import '../../data/models/helpdesk_ticket.dart';
import 'providers/helpdesk_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class HelpdeskScreen extends StatefulWidget {
  const HelpdeskScreen({super.key});

  @override
  State<HelpdeskScreen> createState() => _HelpdeskScreenState();
}

class _HelpdeskScreenState extends State<HelpdeskScreen> {
  int selectedTab = 0;
  String selectedPriority = 'MEDIUM';
  String selectedCategory = '';
  String selectedAssignee = 'Nobody';

  bool _openingTicket = false;
  bool confidential = false;

  Timer? _searchDebounce;

  // Separate filters for each tab: index 0 = My tickets, index 1 = Queue
  final List<String> _statusByTab = ['All', 'All'];
  final List<bool> _overdueByTab = [false, false];
  final List<TextEditingController> _searchByTab = [
    TextEditingController(),
    TextEditingController(),
  ];

  Map<String, dynamic> _loginData() {
    final raw = GetStorageData.readString(GetStorageData.loginData);

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }

    if (raw is Map<String, dynamic>) return raw;

    return {};
  }

  String get _userRole {
    final login = _loginData();

    // Actual login response: loginData['user']['role']
    final user = login['user'];

    final role = user is Map ? user['role'] : null;

    return (role ?? login['userType'] ?? '').toString().trim().toLowerCase();
  }

  List<String> get visibleTabs {
    final role = _userRole;

    if (role == 'user') {
      return ['My tickets'];
    }

    if (role == 'hr') {
      return ['My tickets', 'Queue'];
    }

    return ['My tickets', 'Queue', 'Categories'];
  }

  int get _tabIndex => selectedTab == 1 ? 1 : 0;

  // These always point to the filters of the currently selected tab
  String get selectedStatus => _statusByTab[_tabIndex];

  set selectedStatus(String value) => _statusByTab[_tabIndex] = value;

  bool get overdueOnly => _overdueByTab[_tabIndex];

  set overdueOnly(bool value) => _overdueByTab[_tabIndex] = value;

  TextEditingController get searchController => _searchByTab[_tabIndex];

  final tabs = ['My tickets', 'Queue', 'Categories'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<HelpdeskProvider>();
      p.loadMyTickets();
      p.loadQueueTickets();
      p.loadCategories();
      p.loadAgents(); // <-- add this
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    for (final controller in _searchByTab) {
      controller.dispose();
    }
    super.dispose();
  }

  // LOAD TICKETS FROM API (uses current search / status / overdue filters)
  void _loadTickets({bool? queue}) {
    final p = context.read<HelpdeskProvider>();
    final isQueue = queue ?? selectedTab == 1;
    final tab = isQueue ? 1 : 0;
    final query = _searchByTab[tab].text.trim();

    if (isQueue) {
      p.loadQueueTickets(
        status: _statusByTab[tab],
        query: query,
        overdueOnly: _overdueByTab[tab],
      );
    } else {
      p.loadMyTickets(status: _statusByTab[tab], query: query);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: WorkforceAppBar(
        title: 'Helpdesk',
        actionLabel: 'New ticket',
        onTap: _showNewTicketDialog,
        showAction: true,
        decorated: true,
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tabs(),
                  const SizedBox(height: 10),
                  Expanded(child: _content()),
                ],
              ),
            ),
          ),
          if (context.watch<HelpdeskProvider>().myLoading ||
              context.watch<HelpdeskProvider>().queueLoading)
            const Positioned.fill(child: AppLoaderOverlay()),
        ],
      ),
    );
  }

  // TABS
  Widget _tabs() {
    final visible = visibleTabs;

    return Container(
      height: 45,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: _cardDecoration(),
      child: Row(
        children: List.generate(visible.length, (index) {
          final selected = selectedTab == index;

          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() => selectedTab = index);

                if (index == 0 || index == 1) {
                  _loadTickets(queue: index == 1);
                } else {
                  final p = context.read<HelpdeskProvider>();
                  Future.wait([
                    if (p.agents.isEmpty) p.loadAgents(),
                    p.loadCategories(),
                  ]);
                }
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected
                          ? AppColors.primaryColor
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  visible[index],
                  style: TextStyle(
                    fontFamily: selected
                        ? FontFamily.poppinsSemiBold
                        : FontFamily.poppinsMedium,
                    fontSize: 12,
                    color: selected
                        ? AppColors.primaryColor
                        : AppColors.textDark,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _content() {
    final role = _userRole;

    final maxTab = role == 'user'
        ? 0
        : role == 'hr'
        ? 1
        : 2;

    final currentTab = selectedTab.clamp(0, maxTab);

    switch (currentTab) {
      case 0:
        return _ticketsContent(isQueue: false);

      case 1:
        return _ticketsContent(isQueue: true);

      case 2:
        return _categoriesContent();

      default:
        return _ticketsContent(isQueue: false);
    }
  }

  // TICKET CONTENT
  Widget _ticketsContent({required bool isQueue}) {
    final helpdesk = context.watch<HelpdeskProvider>();

    final List<HelpdeskTicketModel> tickets = isQueue
        ? helpdesk.queueTickets
        : helpdesk.myTickets;
    final bool loading = isQueue ? helpdesk.queueLoading : helpdesk.myLoading;
    final String? error = isQueue ? helpdesk.queueError : helpdesk.myError;

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final mobile = constraints.maxWidth < 570;

              if (mobile) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _searchField(),
                    const SizedBox(height: 5),
                    if (isQueue)
                      Row(
                        children: [
                          Expanded(child: _statusDropdown()),
                          const SizedBox(width: 8),
                          Flexible(child: _overdueOnlyFilter()),
                        ],
                      )
                    else
                      _statusDropdown(),
                  ],
                );
              }

              return Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: constraints.maxWidth * .30,
                    child: _searchField(),
                  ),
                  SizedBox(
                    width: constraints.maxWidth * .25,
                    child: _statusDropdown(),
                  ),
                  if (isQueue) _overdueOnlyFilter(),
                ],
              );
            },
          ),
          const SizedBox(height: 5),
          // TICKET CARDS - NO PAGINATION
          Expanded(
            child: loading
                ? const SizedBox.shrink()
                : error != null
                ? _errorTicketState(error, () => _loadTickets(queue: isQueue))
                : tickets.isEmpty
                ? _emptyTicketState()
                : RefreshIndicator(
                    color: AppColors.primaryColor,
                    onRefresh: () async => _loadTickets(queue: isQueue),
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: tickets.length,
                      padding: const EdgeInsets.only(bottom: 5),
                      itemBuilder: (context, index) {
                        return _ticketCard(tickets[index], isQueue: isQueue);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // TICKET CARD
  Widget _ticketCard(HelpdeskTicketModel ticket, {required bool isQueue}) {
    final myId = context.read<HelpdeskProvider>().myEmployeeId;
    final canChange = isQueue && ticket.employeeId != myId;
    String ticketCategory(HelpdeskTicketModel ticket) {
      final categories = context.read<HelpdeskProvider>().categories;
      final off = categories.any((c) => c.id == ticket.categoryId && !c.active);
      final locked = ticket.category?.confidential == true;

      return '${ticket.categoryName}'
          '${off ? ' (off)' : ''}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.borderColor),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172B29).withValues(alpha: 0.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ticket heading
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5F2),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.primaryColor,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.code,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 10.5,
                        color: AppColors.primaryColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ticket.subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: FontFamily.poppinsSemiBold,
                        fontSize: 13,
                        height: 1.3,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _commonActionButton(
                title: canChange ? 'Change' : 'View',
                icon: canChange
                    ? Icons.edit_outlined
                    : Icons.visibility_outlined,
                onTap: () => _openTicket(ticket, canChange),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Ticket information
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9F8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                _mobileCategoryDetail(
                  Icons.category_outlined,
                  'Category',
                  ticketCategory(ticket),
                ),
                const SizedBox(height: 4),
                _mobileCategoryDetail(
                  Icons.person_outline_rounded,
                  'From',
                  ticket.requesterName,
                ),
                const SizedBox(height: 4),
                _mobileCategoryDetail(
                  Icons.flag_outlined,
                  'Priority',
                  '',
                  trailing: _priorityBadge(ticket.priority),
                ),
                const SizedBox(height: 4),
                _mobileCategoryDetail(
                  Icons.circle_outlined,
                  'Status',
                  '',
                  trailing: _statusBadge(ticket.statusLabel),
                ),
                const SizedBox(height: 4),
                if (ticket.overdue) ...[
                  const SizedBox(height: 4),
                  _mobileCategoryDetail(
                    Icons.warning_amber_rounded,
                    'Due status',
                    '',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE4E2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'OVERDUE',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 9,
                          color: Color(0xFFB42318),
                        ),
                      ),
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

  // PRIORITY BADGE
  Widget _priorityBadge(String priority) {
    final (color, bg) = switch (priority.toUpperCase()) {
      'URGENT' => (const Color(0xFFB42318), const Color(0xFFFEE4E2)),
      'HIGH' => (const Color(0xFFD97706), const Color(0xFFFFF0D9)),
      'LOW' => (const Color(0xFF027A48), const Color(0xFFE1F5EA)),
      _ => (const Color(0xFF2463A6), const Color(0xFFE8F1FC)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        priority,
        style: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 10,
          color: color,
        ),
      ),
    );
  }

  // STATUS BADGE
  Widget _statusBadge(String status) {
    final (color, bg) = switch (status.toLowerCase()) {
      'open' => (const Color(0xFFB54708), const Color(0xFFFFF0D9)),
      'in progress' => (const Color(0xFF175CD3), const Color(0xFFE8F1FC)),
      'resolved' => (const Color(0xFF027A48), const Color(0xFFE1F5EA)),
      _ => (const Color(0xFF667085), const Color(0xFFF0F1F3)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 10,
          color: color,
        ),
      ),
    );
  }

  // COMMON DIALOG CONTAINER
  Widget _commonDialog({
    required BuildContext dialogContext,
    required String title,
    required IconData icon,
    required Widget child,
    double maxWidth = 540,
  }) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dialogTitle(title, icon, dialogContext),
              const SizedBox(height: 20),
              child,
            ],
          ),
        ),
      ),
    );
  }

  Widget _commonActionButton({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF5F2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppColors.primaryDark),
            const SizedBox(width: 4),
            Text(
              title,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                fontSize: 10,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogInfoRow(String title, Widget value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
        ),
        value,
      ],
    );
  }

  Future<void> _openTicket(HelpdeskTicketModel ticket, bool isQueue) async {
    if (_openingTicket) return;
    _openingTicket = true;

    final provider = context.read<HelpdeskProvider>();
    final role = _userRole;
    bool canEdit = isQueue && role.isNotEmpty && role != 'user';
    String? note;

    if (canEdit) {
      try {
        if (await provider.isOwnTicket(ticket)) {
          canEdit = false;
          note = 'This is your own ticket. Another HR or admin must update it.';
        }
      } catch (_) {
        canEdit = false;
        note = 'Could not check the ticket owner. Please try again.';
      }
    }

    _openingTicket = false;
    if (!mounted) return;

    if (canEdit && provider.agents.isEmpty) provider.loadAgents();
    _showTicketDetails(ticket, canEdit: canEdit, note: note);
  }

  void _showTicketDetails(
    HelpdeskTicketModel ticket, {
    required bool canEdit,
    String? note,
  }) {
    final provider = context.read<HelpdeskProvider>();
    final oldAssignee = ticket.assigneeUserId ?? '';

    String status = ticket.status;
    String priority = ticket.priority;
    String assignee = oldAssignee;
    bool saving = false;
    String? saveError;

    Widget dropdown(
      String label,
      String value,
      Map<String, String> items,
      ValueChanged<String> onChanged,
    ) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fieldLabel(label),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: value,
              isExpanded: true,
              decoration: _inputDecoration(''),
              items: items.entries
                  .map(
                    (e) => DropdownMenuItem(
                      value: e.key,
                      child: Text(
                        e.value,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final helpdesk = context.watch<HelpdeskProvider>();

          return _commonDialog(
            dialogContext: dialogContext,
            title: 'Ticket details',
            icon: Icons.confirmation_number_outlined,
            maxWidth: 480,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ticket.code} · ${ticket.requesterName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ticket.subject,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 8),
                Text(ticket.body, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 16),
                _dialogInfoRow('Category', Text(ticket.categoryName)),
                const SizedBox(height: 12),
                _dialogInfoRow('Due date', Text(ticket.dueLabel)),
                const SizedBox(height: 12),
                if (canEdit) ...[
                  dropdown('Status', status, {
                    for (final s in {
                      'OPEN',
                      'IN_PROGRESS',
                      'RESOLVED',
                      'CLOSED',
                      ticket.status,
                    })
                      s: s.replaceAll('_', ' '),
                  }, (v) => setDialogState(() => status = v)),
                  dropdown('Priority', priority, {
                    for (final p in {
                      'LOW',
                      'MEDIUM',
                      'HIGH',
                      'URGENT',
                      ticket.priority,
                    })
                      p: p,
                  }, (v) => setDialogState(() => priority = v)),
                  dropdown('Assignee', assignee, {
                    '': 'Nobody',
                    if (oldAssignee.isNotEmpty)
                      oldAssignee: helpdesk.agentName(oldAssignee),
                    for (final a in helpdesk.agents) a.id.trim(): a.name,
                  }, (v) => setDialogState(() => assignee = v)),
                ] else ...[
                  _dialogInfoRow('Status', _statusBadge(ticket.statusLabel)),
                  const SizedBox(height: 12),
                  _dialogInfoRow('Priority', _priorityBadge(ticket.priority)),
                  const SizedBox(height: 12),
                ],
                if (note != null)
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                if (saveError != null)
                  Text(
                    saveError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB42318),
                    ),
                  ),

                const SizedBox(height: 12),
                TicketRespond(
                  ticketId: ticket.id,
                  onStatusChanged: () {
                    Navigator.pop(dialogContext);
                    _loadTickets(queue: false);
                    _loadTickets(queue: true);
                  },
                ),
                const SizedBox(height: 12),
                TicketComments(
                  ticketId: ticket.id,
                  canPostInternal: canEdit,
                  closed: ticket.status.toUpperCase() == 'CLOSED',
                ),
                const SizedBox(height: 16),
                _dialogActions(
                  context: dialogContext,
                  saveLabel: !canEdit
                      ? 'Close'
                      : saving
                      ? 'Saving...'
                      : 'Save',
                  onSave: () async {
                    if (saving) return;

                    final changes = <String, dynamic>{
                      if (status != ticket.status) 'status': status,
                      if (priority != ticket.priority) 'priority': priority,
                      if (assignee != oldAssignee)
                        'assigneeUserId': assignee.isEmpty ? null : assignee,
                    };

                    if (!canEdit || changes.isEmpty) {
                      Navigator.pop(dialogContext);
                      return;
                    }

                    setDialogState(() {
                      saving = true;
                      saveError = null;
                    });

                    try {
                      await provider.updateTicket(ticket.id, changes);
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (mounted) _loadTickets(queue: true);
                    } catch (e) {
                      if (!dialogContext.mounted) return;
                      setDialogState(() {
                        saving = false;
                        saveError = e.toString().replaceFirst(
                          'Exception: ',
                          '',
                        );
                      });
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // EMPTY STATE
  Widget _emptyTicketState() {
    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.confirmation_number_outlined,
            size: 42,
            color: AppColors.primaryColor.withValues(alpha: 0.35),
          ),
          const SizedBox(height: 12),
          const Text(
            'No tickets found',
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 14,
              color: Color(0xFF555F5B),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Try changing your search or filters.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  // ERROR STATE
  Widget _errorTicketState(String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: const Color(0xFFB42318).withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load tickets',
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 14,
              color: Color(0xFF555F5B),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
          const SizedBox(height: 14),
          _primaryButton('Retry', Icons.refresh_rounded, onRetry),
        ],
      ),
    );
  }

  Widget _overdueOnlyFilter() {
    return Row(
      mainAxisSize: MainAxisSize.min,

      children: [
        Checkbox(
          value: overdueOnly,
          onChanged: (value) {
            setState(() => overdueOnly = value ?? false);
            _loadTickets();
          },
          activeColor: const Color(0xFF16A36A),
        ),
        const Text(
          'Overdue Only',
          style: TextStyle(
            fontFamily: FontFamily.poppinsMedium,
            fontSize: 13,
            color: Color(0xFF344054),
          ),
        ),
      ],
    );
  }

  Widget _searchField() {
    return SizedBox(
      height: 44,
      child: TextField(
        key: ValueKey('search-$selectedTab'),
        controller: searchController,
        onChanged: (_) {
          _searchDebounce?.cancel();
          _searchDebounce = Timer(
            const Duration(milliseconds: 400),
            _loadTickets,
          );
        },
        style: const TextStyle(
          fontFamily: FontFamily.poppinsRegular,
          fontSize: 13,
          color: AppColors.textDark,
        ),
        decoration: _inputDecoration(
          'Search subject or name',
          prefix: const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.textGrey,
          ),
        ),
      ),
    );
  }

  Widget _statusDropdown() {
    return SizedBox(
      height: 44,
      child: DropdownButtonFormField<String>(
        key: ValueKey('status-$selectedTab'),
        initialValue: selectedStatus,
        isExpanded: true,
        borderRadius: BorderRadius.circular(16),
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: AppColors.textGrey,
        ),
        decoration: _inputDecoration(''),
        items: ['All', 'Open', 'In progress', 'Resolved', 'Closed'].map((
          value,
        ) {
          return DropdownMenuItem(
            value: value,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsRegular,
                fontSize: 13,
                color: AppColors.textDark,
              ),
            ),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() => selectedStatus = value);
            _loadTickets();
          }
        },
      ),
    );
  }

  // CATEGORIES

  Widget _categoriesContent() {
    final helpdesk = context.watch<HelpdeskProvider>();
    final categories = helpdesk.categories;

    return SingleChildScrollView(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: _primaryButton(
                'Add category',
                Icons.add_rounded,
                () => _showCategoryDialog(),
              ),
            ),
            const SizedBox(height: 12),

            if (helpdesk.categoriesLoading && categories.isEmpty)
              const SizedBox(height: 30)
            else if (helpdesk.categoriesError != null && categories.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        helpdesk.categoriesError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 12,
                          color: AppColors.textGrey,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _primaryButton(
                        'Retry',
                        Icons.refresh_rounded,
                        () => helpdesk.loadCategories(),
                      ),
                    ],
                  ),
                ),
              )
            else if (categories.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text(
                    'No categories available',
                    style: TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      fontSize: 12,
                      color: Color(0xFF89938F),
                    ),
                  ),
                ),
              ),

            ...categories.map((category) {
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFDCEBE5)),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF172B29).withValues(alpha: 0.035),
                      blurRadius: 9,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: 32,
                          width: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF5F2),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.folder_outlined,
                            color: AppColors.primaryColor,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            category.active
                                ? category.name
                                : '${category.name} (off)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: FontFamily.poppinsSemiBold,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        _commonActionButton(
                          title: 'Edit',
                          icon: Icons.edit_outlined,
                          onTap: () => _showCategoryDialog(category: category),
                        ),
                      ],
                    ),

                    const SizedBox(height: 11),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F9F8),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 9,
                        children: [
                          _mobileCategoryDetail(
                            Icons.schedule_rounded,
                            'Reply within',
                            '${category.slaHours} hours',
                          ),
                          _mobileCategoryDetail(
                            Icons.person_outline_rounded,
                            'Assignee',
                            helpdesk.agentName(category.defaultAssigneeUserId),
                          ),
                          _mobileCategoryDetail(
                            Icons.lock_outline_rounded,
                            'Confidential',
                            category.confidential
                                ? 'Yes (${category.viewerUserIds.length} people)'
                                : 'No',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _mobileCategoryDetail(
    IconData icon,
    String title,
    String value, {
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryColor),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsRegular,
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child:
              trailing ??
              Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: FontFamily.poppinsMedium,
                  fontSize: 12,
                  color: AppColors.textDark,
                ),
              ),
        ),
      ],
    );
  }

  // CATEGORY DIALOG - COMMON DIALOG LAYOUT (add + edit, uses the API)

  void _showCategoryDialog({HelpdeskCategory? category}) {
    final helpdeskProvider = context.read<HelpdeskProvider>();

    if (helpdeskProvider.agents.isEmpty && !helpdeskProvider.agentsLoading) {
      helpdeskProvider.loadAgents();
    }

    final nameController = TextEditingController(text: category?.name ?? '');

    final hoursController = TextEditingController(
      text: '${category?.slaHours ?? 48}',
    );

    String? assigneeId = category?.defaultAssigneeUserId?.trim();

    bool isConfidential = category?.confidential ?? false;
    bool isActive = category?.active ?? true;
    final Set<String> viewerIds = {...?category?.viewerUserIds};
    bool saving = false;
    String? saveError;

    const nobodyValue = '__nobody__';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final helpdesk = context.watch<HelpdeskProvider>();
            final agents = helpdesk.agents;

            final normalizedId = assigneeId?.trim() ?? '';

            final matchingAgents = agents.where(
              (agent) => agent.id.trim() == normalizedId,
            );

            final selectedAgentValue =
                normalizedId.isNotEmpty && matchingAgents.isNotEmpty
                ? matchingAgents.first.id.trim()
                : nobodyValue;

            return _commonDialog(
              dialogContext: dialogContext,
              title: category == null ? 'Add category' : 'Edit category',
              icon: Icons.category_outlined,
              maxWidth: 560,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Name'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameController,
                    decoration: _inputDecoration('Enter category name'),
                  ),
                  const SizedBox(height: 15),

                  _fieldLabel('Reply within (hours)'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: hoursController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('48'),
                  ),
                  const SizedBox(height: 15),

                  _fieldLabel('Default assignee'),
                  const SizedBox(height: 8),

                  DropdownButtonFormField<String>(
                    key: ValueKey(
                      'assignee-${category?.id ?? 'new'}-'
                      '${agents.length}-$normalizedId',
                    ),
                    initialValue: selectedAgentValue,
                    borderRadius: BorderRadius.circular(16),
                    isExpanded: true,
                    decoration: _inputDecoration(''),
                    items: [
                      const DropdownMenuItem<String>(
                        value: nobodyValue,
                        child: Text(
                          'Nobody',
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsRegular,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      ...agents.map((agent) {
                        return DropdownMenuItem<String>(
                          value: agent.id.trim(),
                          child: Text(
                            agent.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: FontFamily.poppinsRegular,
                              fontSize: 13,
                            ),
                          ),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      if (value == null) return;

                      setDialogState(() {
                        assigneeId = value == nobodyValue ? null : value.trim();
                      });

                      debugPrint('DROPDOWN SELECTED ASSIGNEE ID: $assigneeId');
                    },
                  ),

                  if (helpdesk.agentsLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Loading agents...',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 11,
                          color: AppColors.textGrey,
                        ),
                      ),
                    )
                  else if (helpdesk.agentsError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        helpdesk.agentsError!,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 11,
                          color: Color(0xFFB42318),
                        ),
                      ),
                    ),

                  const SizedBox(height: 10),

                  _dialogCheckbox(
                    title: 'Confidential (only named people see it)',
                    value: isConfidential,
                    onChanged: (value) {
                      setDialogState(() {
                        isConfidential = value;
                      });
                    },
                  ),
                  if (isConfidential) ...[
                    _fieldLabel('Who can see it'),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.borderColor),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Column(
                        children: agents.map((agent) {
                          final id = agent.id.trim();

                          return CheckboxListTile(
                            dense: true,
                            activeColor: AppColors.primaryColor,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              agent.name,
                              style: const TextStyle(
                                fontFamily: FontFamily.poppinsRegular,
                                fontSize: 13,
                                color: AppColors.textDark,
                              ),
                            ),
                            value: viewerIds.contains(id),
                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  viewerIds.add(id);
                                } else {
                                  viewerIds.remove(id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 0),
                  ],

                  if (category != null)
                    _dialogCheckbox(
                      title: 'Active',
                      value: isActive,
                      onChanged: (value) {
                        setDialogState(() {
                          isActive = value;
                        });
                      },
                    ),

                  if (saveError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        saveError!,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 12,
                          color: Color(0xFFB42318),
                        ),
                      ),
                    ),

                  const SizedBox(height: 12),

                  _dialogActions(
                    context: dialogContext,
                    saveLabel: saving ? 'Saving...' : 'Save',
                    onSave: () async {
                      if (saving) return;

                      final name = nameController.text.trim();
                      final hours = int.tryParse(hoursController.text.trim());

                      if (name.isEmpty || hours == null || hours <= 0) {
                        setDialogState(() {
                          saveError =
                              'Enter a name and valid reply hours (more than 0).';
                        });
                        return;
                      }

                      // Validate selected agent against loaded agents.
                      final selectedId = assigneeId?.trim() ?? '';

                      if (selectedId.isNotEmpty &&
                          !agents.any(
                            (agent) => agent.id.trim() == selectedId,
                          )) {
                        setDialogState(() {
                          saveError =
                              'Selected agent is not available. Please reload agents.';
                        });
                        return;
                      }

                      setDialogState(() {
                        saving = true;
                        saveError = null;
                      });

                      try {
                        debugPrint(
                          'SAVING CATEGORY ASSIGNEE ID: '
                          '${selectedId.isEmpty ? null : selectedId}',
                        );

                        if (category == null) {
                          await helpdeskProvider.createCategory(
                            name: name,
                            slaHours: hours,
                            defaultAssigneeUserId: selectedId.isEmpty
                                ? null
                                : selectedId,
                            confidential: isConfidential,
                            viewerUserIds: viewerIds.toList(), // add
                          );
                        } else {
                          await helpdeskProvider.updateCategory(
                            category.id,
                            name: name,
                            slaHours: hours,
                            defaultAssigneeUserId: selectedId.isEmpty
                                ? null
                                : selectedId,
                            clearAssignee:
                                selectedId.isEmpty &&
                                category.defaultAssigneeUserId != null,
                            confidential: isConfidential,
                            viewerUserIds: viewerIds.toList(),
                            isActive: isActive,
                          );
                        }

                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }

                        if (!mounted) return;

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              category == null
                                  ? 'Category added successfully'
                                  : 'Category updated successfully',
                            ),
                            backgroundColor: AppColors.primaryColor,
                          ),
                        );
                      } catch (e) {
                        if (!dialogContext.mounted) return;

                        setDialogState(() {
                          saving = false;
                          saveError = e.toString().replaceFirst(
                            'Exception: ',
                            '',
                          );
                        });
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    ).then((_) {
      Future.delayed(const Duration(milliseconds: 400), () {
        nameController.dispose();
        hoursController.dispose();
      });
    });
  }

  Widget _dialogCheckbox({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return CheckboxListTile(
      value: value,
      activeColor: AppColors.primaryColor,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsRegular,
          fontSize: 13,
          color: AppColors.textDark,
        ),
      ),
      onChanged: (value) => onChanged(value ?? false),
    );
  }

  // NEW TICKET DIALOG - COMMON DIALOG LAYOUT
  void _showNewTicketDialog() {
    final subjectController = TextEditingController();
    final detailsController = TextEditingController();

    final helpdeskProvider = context.read<HelpdeskProvider>();
    if (helpdeskProvider.categories.isEmpty) {
      helpdeskProvider.loadCategories();
    }

    String category = ''; // selected category id
    String priority = 'MEDIUM';
    PlatformFile? pickedFile;
    bool saving = false;
    String? saveError;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final categories = context.watch<HelpdeskProvider>().categories;

            return _commonDialog(
              dialogContext: dialogContext,
              title: 'New ticket',
              icon: Icons.confirmation_number_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Category'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey('ticket-category-${categories.length}'),
                    initialValue: category.isEmpty ? null : category,
                    isExpanded: true,
                    hint: const Text(
                      'Select',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsRegular,
                        fontSize: 13,
                      ),
                    ),
                    decoration: _inputDecoration(''),
                    items: categories.where((item) => item.active).map((item) {
                      return DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.name,
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => category = value);
                      }
                    },
                  ),
                  const SizedBox(height: 15),
                  _fieldLabel('Subject'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: subjectController,
                    decoration: _inputDecoration('Enter ticket subject'),
                  ),
                  const SizedBox(height: 15),
                  _fieldLabel('Details'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: detailsController,
                    maxLines: 5,
                    minLines: 4,
                    decoration: _inputDecoration('Describe your issue...'),
                  ),
                  const SizedBox(height: 15),
                  _fieldLabel('Priority'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: priority,
                    isExpanded: true,
                    decoration: _inputDecoration(''),
                    items: ['LOW', 'MEDIUM', 'HIGH', 'URGENT'].map((value) {
                      return DropdownMenuItem(
                        value: value,
                        child: Text(
                          value,
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => priority = value);
                      }
                    },
                  ),
                  const SizedBox(height: 15),
                  _fieldLabel('Attachment (image or PDF)'),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: saving
                        ? null
                        : () async {
                            final result = await FilePicker.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                            );
                            if (result.isEmpty) return;
                            final file = result.first;

                            final path = file.path;
                            if (path == null) {
                              setDialogState(() {
                                saveError = 'Could not read the selected file.';
                              });
                              return;
                            }

                            final bytes = await File(path).length();
                            if (bytes > 5 * 1024 * 1024) {
                              setDialogState(() {
                                saveError = 'File must be smaller than 5 MB.';
                              });
                              return;
                            }

                            setDialogState(() {
                              pickedFile = file;
                              saveError = null;
                            });
                          },
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.borderColor),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.attach_file_rounded,
                            size: 19,
                            color: AppColors.primaryColor,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              pickedFile == null
                                  ? 'Choose file'
                                  : pickedFile!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: FontFamily.poppinsRegular,
                                fontSize: 13,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          if (pickedFile != null)
                            GestureDetector(
                              onTap: saving
                                  ? null
                                  : () =>
                                        setDialogState(() => pickedFile = null),
                              child: const Icon(
                                Icons.close_rounded,
                                color: AppColors.textGrey,
                                size: 20,
                              ),
                            )
                          else
                            const Icon(
                              Icons.upload_file_rounded,
                              color: AppColors.textGrey,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (saveError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        saveError!,
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsRegular,
                          fontSize: 12,
                          color: Color(0xFFB42318),
                        ),
                      ),
                    ),
                  _dialogActions(
                    context: dialogContext,
                    saveLabel: saving ? 'Sending...' : 'Send',
                    onSave: () async {
                      if (saving) return;

                      if (category.isEmpty ||
                          subjectController.text.trim().isEmpty ||
                          detailsController.text.trim().isEmpty) {
                        setDialogState(() {
                          saveError =
                              'Select a category and enter subject and details.';
                        });
                        return;
                      }

                      setDialogState(() {
                        saving = true;
                        saveError = null;
                      });

                      try {
                        final attachments = <Map<String, String>>[];
                        if (pickedFile != null) {
                          final att = await helpdeskProvider.uploadAttachment(
                            path: pickedFile!.path!,
                            fileName: pickedFile!.name,
                          );
                          attachments.add(att.toJson());
                        }

                        await helpdeskProvider.createTicket(
                          categoryId: category,
                          subject: subjectController.text.trim(),
                          body: detailsController.text.trim(),
                          priority: priority,
                          attachments: attachments,
                        );

                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        if (!mounted) return;

                        setState(() {
                          selectedTab = 0;
                          selectedStatus = 'All';
                          overdueOnly = false;
                          searchController.clear();
                        });

                        _loadTickets(queue: false);
                        _loadTickets(queue: true);

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Ticket created successfully'),
                            backgroundColor: AppColors.primaryColor,
                          ),
                        );
                      } catch (e) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          saving = false;
                          saveError = e.toString().replaceFirst(
                            'Exception: ',
                            '',
                          );
                        });
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    ).then((_) {
      Future.delayed(const Duration(milliseconds: 400), () {
        subjectController.dispose();
        detailsController.dispose();
      });
    });
  }

  // COMMON DIALOG WIDGETS
  Widget _dialogTitle(String title, IconData icon, BuildContext dialogContext) {
    return Row(
      children: [
        Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F4F0),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppColors.primaryColor, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsBold,
              fontSize: 18,
              color: AppColors.textDark,
            ),
          ),
        ),
        IconButton(
          onPressed: () => Navigator.pop(dialogContext),
          icon: const Icon(Icons.close_rounded, color: AppColors.textGrey),
        ),
      ],
    );
  }

  Widget _fieldLabel(String value) {
    return Text(
      value,
      style: const TextStyle(
        fontFamily: FontFamily.poppinsSemiBold,
        fontSize: 12,
        color: AppColors.textDark,
      ),
    );
  }

  Widget _dialogActions({
    required BuildContext context,
    required FutureOr<void> Function() onSave,
    String saveLabel = 'Save',
  }) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              side: const BorderSide(color: AppColors.borderColor),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontFamily: FontFamily.poppinsSemiBold),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton(
            onPressed: onSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              saveLabel,
              style: const TextStyle(fontFamily: FontFamily.poppinsSemiBold),
            ),
          ),
        ),
      ],
    );
  }

  // COMMON UI HELPERS
  Widget _primaryButton(String title, IconData icon, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        minimumSize: const Size(0, 43),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 7),
          Text(
            title,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, {Widget? prefix}) {
    return InputDecoration(
      hintText: hint.isEmpty ? null : hint,
      hintStyle: const TextStyle(
        fontFamily: FontFamily.poppinsRegular,
        fontSize: 13,
        color: AppColors.textGrey,
      ),
      prefixIcon: prefix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: AppColors.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: AppColors.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: AppColors.primaryColor, width: 1.2),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryColor.withValues(alpha: 0.05),
          blurRadius: 15,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }
}

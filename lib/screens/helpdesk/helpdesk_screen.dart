
import 'package:flutter/material.dart';

class HelpdeskScreen extends StatefulWidget {
  const HelpdeskScreen({super.key});

  @override
  State<HelpdeskScreen> createState() => _HelpdeskScreenState();
}

class _HelpdeskScreenState extends State<HelpdeskScreen> {
  int selectedTab = 0;
  String selectedStatus = 'All';

  final TextEditingController searchController = TextEditingController();

  final List<String> tabs = [
    'My tickets',
    'Queue',
    'Categories',
  ];

  static const Color primary = Color(0xFF246F63);
  static const Color primaryDark = Color(0xFF17584F);
  static const Color background = Color(0xFFEAF7F5);
  static const Color textDark = Color(0xFF172B29);
  static const Color textGrey = Color(0xFF747E7B);
  static const Color borderColor = Color(0xFFE1E8E5);

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: primary,
          ),
        ),
        title: const Text(
          'Helpdesk',
          style: TextStyle(
            fontFamily: 'Inter_Bold',
            fontSize: 19,
            color: textDark,
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.all(
                constraints.maxWidth < 400 ? 12 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(),
                  const SizedBox(height: 16),
                  _tabs(),
                  const SizedBox(height: 16),
                  _content(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _header() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 480;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(isMobile ? 16 : 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.06),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: isMobile ? 46 : 52,
                    width: isMobile ? 46 : 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5F4F0),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: Color(0xFF24796B),
                      size: 29,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Helpdesk',
                          style: TextStyle(
                            fontFamily: 'Inter_Bold',
                            fontSize: 19,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Ask HR, payroll or IT. Confidential topics are seen only by the people named on them.',
                          style: TextStyle(
                            fontFamily: 'Inter_Regular',
                            fontSize: 12,
                            height: 1.5,
                            color: textGrey,
                          ),
                        ),
                        if (!isMobile) ...[
                          const SizedBox(height: 3),
                        ],
                      ],
                    ),
                  ),
                  if (!isMobile) ...[
                    const SizedBox(width: 12),
                    _newTicketButton(),
                  ],
                ],
              ),
              if (isMobile) ...[
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: _newTicketButton(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _newTicketButton() {
    return ElevatedButton.icon(
      onPressed: _showNewTicketDialog,
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        minimumSize: const Size(0, 43),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
      icon: const Icon(Icons.add_rounded, size: 19),
      label: const Text(
        'New ticket',
        style: TextStyle(
          fontFamily: 'Inter_SemiBold',
          fontSize: 13,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // TABS
  // --------------------------------------------------

  Widget _tabs() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final selected = selectedTab == index;

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  selectedTab = index;
                });
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected
                          ? primary
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tabs[index],
                    style: TextStyle(
                      fontFamily: selected
                          ? 'Inter_SemiBold'
                          : 'Inter_Medium',
                      fontSize: 13,
                      color: selected
                          ? primary
                          : const Color(0xFF535D5A),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // --------------------------------------------------
  // CONTENT
  // --------------------------------------------------

  Widget _content() {
    if (selectedTab == 2) {
      return _categoriesContent();
    }

    return _ticketsContent();
  }

  // --------------------------------------------------
  // TICKETS
  // --------------------------------------------------

  Widget _ticketsContent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 380;

              final search = _searchField();
              final dropdown = _statusDropdown();

              if (isMobile) {
                return Column(
                  children: [
                    search,
                    const SizedBox(height: 10),
                    dropdown,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: search,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: dropdown,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _ticketTable(),
          const SizedBox(height: 13),
          _pagination(),
        ],
      ),
    );
  }

  Widget _searchField() {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: searchController,
        style: const TextStyle(
          fontFamily: 'Inter_Regular',
          fontSize: 13,
          color: textDark,
        ),
        decoration: InputDecoration(
          hintText: 'Search subject or name',
          hintStyle: const TextStyle(
            color: Color(0xFF929B98),
            fontSize: 13,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 20,
            color: Color(0xFF87938F),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
          ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(
              color: primary,
              width: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusDropdown() {
    return SizedBox(
      height: 44,
      child: DropdownButtonFormField<String>(
        value: selectedStatus,
        isExpanded: true,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: textGrey,
        ),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: borderColor),
          ),
        ),
        items: [
          'All',
          'Open',
          'In progress',
          'Resolved',
          'Closed',
        ].map((value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Inter_Regular',
                fontSize: 13,
                color: textDark,
              ),
            ),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() {
              selectedStatus = value;
            });
          }
        },
      ),
    );
  }

  // --------------------------------------------------
  // TABLE
  // --------------------------------------------------

  Widget _ticketTable() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tableWidth = constraints.maxWidth < 600
            ? 650.0
            : constraints.maxWidth;

        return ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Column(
                children: [
                  Container(
                    height: 46,
                    color: const Color(0xFFF1F7F5),
                    child: const Row(
                      children: [
                        _TableHeader(title: 'Ticket', flex: 2),
                        _TableHeader(title: 'Category', flex: 2),
                        _TableHeader(title: 'Priority', flex: 2),
                        _TableHeader(title: 'Status', flex: 2),
                        _TableHeader(title: 'Due', flex: 1),
                      ],
                    ),
                  ),
                  Container(
                    height: 78,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFE6ECE9)),
                        bottom: BorderSide(color: Color(0xFFE6ECE9)),
                      ),
                    ),
                    child: const Text(
                      'No tickets.',
                      style: TextStyle(
                        fontFamily: 'Inter_Medium',
                        fontSize: 14,
                        color: Color(0xFF555F5B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // PAGINATION
  // --------------------------------------------------

  Widget _pagination() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 370) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '0 results',
                style: TextStyle(
                  fontFamily: 'Inter_Regular',
                  fontSize: 13,
                  color: Color(0xFF525C58),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _pageButton('Previous'),
                  const SizedBox(width: 8),
                  const Text(
                    '1 / 1',
                    style: TextStyle(
                      fontFamily: 'Inter_Medium',
                      fontSize: 12,
                      color: Color(0xFF535D59),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _pageButton('Next'),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            const Expanded(
              child: Text(
                '0 results',
                style: TextStyle(
                  fontFamily: 'Inter_Regular',
                  fontSize: 13,
                  color: Color(0xFF525C58),
                ),
              ),
            ),
            _pageButton('Previous'),
            const SizedBox(width: 10),
            const Text(
              'Page 1 / 1',
              style: TextStyle(
                fontFamily: 'Inter_Medium',
                fontSize: 12,
                color: Color(0xFF535D59),
              ),
            ),
            const SizedBox(width: 10),
            _pageButton('Next'),
          ],
        );
      },
    );
  }

  Widget _pageButton(String title) {
    return OutlinedButton(
      onPressed: null,
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        disabledForegroundColor: const Color(0xFFA3B5AF),
        side: const BorderSide(color: Color(0xFFE2EAE6)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        minimumSize: const Size(0, 40),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Inter_Medium',
          fontSize: 11,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CATEGORIES
  // --------------------------------------------------

  Widget _categoriesContent() {
    final categories = [
      (
      'HR & Payroll',
      Icons.payments_rounded,
      'Salary and payroll related queries',
      ),
      (
      'IT Support',
      Icons.computer_rounded,
      'Technical issues and assistance',
      ),
      (
      'Attendance',
      Icons.calendar_month_rounded,
      'Attendance and punch related issues',
      ),
      (
      'General',
      Icons.help_outline_rounded,
      'Other questions and support',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Helpdesk categories',
            style: TextStyle(
              fontFamily: 'Inter_SemiBold',
              fontSize: 16,
              color: Color(0xFF253A35),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Choose a category for your support request.',
            style: TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 12,
              color: textGrey,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount =
              constraints.maxWidth >= 550 ? 3 : 2;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: categories.length,
                gridDelegate:
                SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 120,
                ),
                itemBuilder: (context, index) {
                  final category = categories[index];

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F8F6),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: const Color(0xFFE3EFEB),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 36,
                          width: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE1F1EC),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            category.$2,
                            color: primary,
                            size: 21,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          category.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter_SemiBold',
                            fontSize: 12,
                            color: Color(0xFF344943),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          category.$3,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter_Regular',
                            fontSize: 10,
                            height: 1.3,
                            color: textGrey,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // NEW TICKET DIALOG
  // --------------------------------------------------

  void _showNewTicketDialog() {
    final subjectController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F4F0),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.confirmation_number_outlined,
                        color: primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'New ticket',
                        style: TextStyle(
                          fontFamily: 'Inter_Bold',
                          fontSize: 18,
                          color: textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Subject',
                  style: TextStyle(
                    fontFamily: 'Inter_SemiBold',
                    fontSize: 13,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: subjectController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Enter ticket subject',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: textGrey,
                    ),
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(
                        color: borderColor,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(
                        color: borderColor,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(
                        color: primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pop(dialogContext),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textGrey,
                          side: const BorderSide(
                            color: borderColor,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Create',
                          style: TextStyle(
                            fontFamily: 'Inter_SemiBold',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).then((_) {
      subjectController.dispose();
    });
  }
}

// --------------------------------------------------
// TABLE HEADER WIDGET
// --------------------------------------------------

class _TableHeader extends StatelessWidget {
  final String title;
  final int flex;

  const _TableHeader({
    required this.title,
    required this.flex,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Inter_SemiBold',
            fontSize: 12,
            color: Color(0xFF45534F),
          ),
        ),
      ),
    );
  }
}

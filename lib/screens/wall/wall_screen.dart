import 'package:flutter/material.dart';

import '../../core/widgets/workforce_app_bar.dart';

class WallScreen extends StatefulWidget {
  const WallScreen({super.key});

  @override
  State<WallScreen> createState() => _WallScreenState();
}

class _WallScreenState extends State<WallScreen> {
  static const Color primary = Color(0xFF287D70);
  static const Color primaryDark = Color(0xFF17675D);
  static const Color background = Color(0xFFEDF7F5);
  static const Color textDark = Color(0xFF202B2A);
  static const Color textGrey = Color(0xFF78827F);

  int selectedTab = 0;
  bool showComments = false;

  final commentController = TextEditingController();
  final postController = TextEditingController();
  final titleController = TextEditingController();

  final List<Map<String, dynamic>> posts = [
    {
      'name': 'Gelai Admin',
      'initial': 'GA',
      'date': '2026-12-03',
      'content':
          'Welcome to the company wall. Share updates, wins and shout-outs here.',
      'type': 'organization',
      'reactions': <String, int>{
        '👍': 1,
        '❤️': 0,
        '😂': 0,
        '👏': 0,
        '💡': 0,
        '🤔': 0,
      },
      'comments': <String>['Great initiative!'],
    },
  ];

  final List<Map<String, String>> holidays = [
    {'name': 'Christmas', 'date': '2026-12-25', 'day': 'Friday'},
    {'name': 'New Year', 'date': '2027-01-01', 'day': 'Friday'},
    {'name': 'Makar Sankranti', 'date': '2027-01-14', 'day': 'Thursday'},
    {'name': 'Republic Day', 'date': '2027-01-26', 'day': 'Tuesday'},
    {'name': 'Holi', 'date': '2027-03-22', 'day': 'Monday'},
    {'name': 'Independence Day', 'date': '2027-08-15', 'day': 'Sunday'},
    {'name': 'Gandhi Jayanti', 'date': '2027-10-02', 'day': 'Saturday'},
  ];

  @override
  void dispose() {
    commentController.dispose();
    postController.dispose();
    titleController.dispose();
    super.dispose();
  }

  // CREATE POST / ANNOUNCEMENT DIALOG
  void addPost(bool announcement) {
    postController.clear();
    titleController.clear();

    bool acknowledgementRequired = false;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return Dialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(19),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 26, 28, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        announcement ? 'New announcement' : 'New post',
                        style: const TextStyle(
                          fontFamily: 'Inter_Bold',
                          fontSize: 21,
                          color: textDark,
                        ),
                      ),

                      const SizedBox(height: 20),

                      if (announcement) ...[
                        _dialogLabel('Title'),
                        const SizedBox(height: 9),

                        TextField(
                          controller: titleController,
                          maxLines: 1,
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(
                            fontFamily: 'Inter_Regular',
                            fontSize: 14,
                            color: textDark,
                          ),
                          decoration: _dialogInputDecoration(),
                        ),

                        const SizedBox(height: 17),

                        _dialogLabel('Description'),
                        const SizedBox(height: 9),
                      ] else ...[
                        _dialogLabel('Post'),
                        const SizedBox(height: 10),
                      ],

                      TextField(
                        controller: postController,
                        minLines: 5,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                        style: const TextStyle(
                          fontFamily: 'Inter_Regular',
                          fontSize: 14,
                          height: 1.5,
                          color: textDark,
                        ),
                        decoration: _dialogInputDecoration(),
                      ),

                      if (announcement) ...[
                        const SizedBox(height: 14),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE1E7E5)),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              dialogSetState(() {
                                acknowledgementRequired =
                                    !acknowledgementRequired;
                              });
                            },
                            child: Row(
                              children: [
                                Checkbox(
                                  value: acknowledgementRequired,
                                  activeColor: primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  side: const BorderSide(
                                    color: Color(0xFF9AA5A1),
                                  ),
                                  onChanged: (value) {
                                    dialogSetState(() {
                                      acknowledgementRequired = value ?? false;
                                    });
                                  },
                                ),
                                const Expanded(
                                  child: Text(
                                    'Acknowledgement required',
                                    style: TextStyle(
                                      fontFamily: 'Inter_SemiBold',
                                      fontSize: 13,
                                      color: textDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryDark,
                              side: const BorderSide(color: Color(0xFFD8E4E0)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 17,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                fontFamily: 'Inter_SemiBold',
                                fontSize: 14,
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          ElevatedButton(
                            onPressed: () {
                              final content = postController.text.trim();
                              final title = titleController.text.trim();

                              if (content.isEmpty) return;
                              if (announcement && title.isEmpty) return;

                              setState(() {
                                posts.insert(0, {
                                  'name': 'Gelai Admin',
                                  'initial': 'Y',
                                  'date': DateTime.now().toString().substring(
                                    0,
                                    10,
                                  ),
                                  'title': announcement ? title : '',
                                  'content': content,
                                  'type': announcement
                                      ? 'announcement'
                                      : 'organization',
                                  'acknowledgementRequired':
                                      announcement && acknowledgementRequired,
                                  'acknowledged': false,
                                  'reactions': <String, int>{
                                    '👍': 0,
                                    '❤️': 0,
                                    '😂': 0,
                                    '👏': 0,
                                    '💡': 0,
                                    '🤔': 0,
                                  },
                                  'comments': <String>[],
                                });

                                selectedTab = announcement ? 1 : 0;
                              });

                              Navigator.pop(dialogContext);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shadowColor: primary.withValues(alpha: 0.25),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Publish',
                              style: TextStyle(
                                fontFamily: 'Inter_Bold',
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // DIALOG COMMON WIDGETS
  Widget _dialogLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: 'Inter_Medium',
        fontSize: 13,
        color: Color(0xFF48534F),
      ),
    );
  }

  InputDecoration _dialogInputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFDDE4E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFDDE4E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: primary, width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: const WorkforceAppBar(
        title: 'Wall',
        onTap: null,
        showAction: false,
        decorated: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            children: [
              _header(),
              const SizedBox(height: 16),
              _tabs(),
              const SizedBox(height: 16),

              if (selectedTab == 0 || selectedTab == 1)
                ...posts
                    .where(
                      (post) => selectedTab == 0
                          ? post['type'] != 'announcement'
                          : post['type'] == 'announcement',
                    )
                    .map(
                      (post) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _postCard(post),
                      ),
                    ),

              if (selectedTab == 2) _holidayList(),

              if (selectedTab != 2 &&
                  posts
                      .where(
                        (post) => selectedTab == 0
                            ? post['type'] != 'announcement'
                            : post['type'] == 'announcement',
                      )
                      .isEmpty)
                _emptyState(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.05),
            blurRadius: 10,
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Company Wall',
                      style: TextStyle(
                        fontFamily: 'Inter_Bold',
                        fontSize: 16,
                        color: textDark,
                      ),
                    ),
                    Text(
                      'Posts, announcements and holidays',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter_Regular',
                        fontSize: 10,
                        color: textGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  'New post',
                  Icons.add,
                  () => addPost(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _actionButton(
                  'Announcement',
                  Icons.campaign_outlined,
                  () => addPost(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontFamily: 'Inter_SemiBold', fontSize: 12),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _tabs() {
    final tabs = ['Posts', 'Announcements', 'Holidays'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final selected = selectedTab == index;

          return Expanded(
            child: InkWell(
              onTap: () => setState(() => selectedTab = index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 12.5,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? primary : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  tabs[index],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: selected ? 'Inter_SemiBold' : 'Inter_Medium',
                    fontSize: 12,
                    color: selected ? primary : textGrey,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ANNOUNCEMENT ACKNOWLEDGEMENT BUTTON
  Widget _acknowledgementButton(Map<String, dynamic> post) {
    final acknowledged = post['acknowledged'] == true;

    if (acknowledged) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5EE),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Acknowledged',
          style: TextStyle(
            fontFamily: 'Inter_SemiBold',
            fontSize: 10,
            color: Color(0xFF287D55),
          ),
        ),
      );
    }

    return SizedBox(
      height: 40,
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            post['acknowledged'] = true;
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: primary.withValues(alpha: 0.2),
          padding: const EdgeInsets.symmetric(horizontal: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text(
          'Acknowledge',
          style: TextStyle(fontFamily: 'Inter_SemiBold', fontSize: 12),
        ),
      ),
    );
  }

  // POST / ANNOUNCEMENT CARD
  Widget _postCard(Map<String, dynamic> post) {
    final reactions = post['reactions'] as Map<String, int>;
    final comments = post['comments'] as List<String>;
    final isAnnouncement = post['type'] == 'announcement';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post / Announcement Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFFECE9FA),
                child: Text(
                  post['initial'],
                  style: const TextStyle(
                    fontFamily: 'Inter_Bold',
                    color: Color(0xFF5145A5),
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isAnnouncement &&
                        (post['title'] ?? '').toString().isNotEmpty)
                      Text(
                        post['title'],
                        style: const TextStyle(
                          fontFamily: 'Inter_Bold',
                          fontSize: 15,
                          color: textDark,
                        ),
                      ),

                    if (!isAnnouncement)
                      Text(
                        post['name'],
                        style: const TextStyle(
                          fontFamily: 'Inter_SemiBold',
                          color: textDark,
                          fontSize: 13,
                        ),
                      ),
                    Text(
                      '${post['name']}  ·  ${post['date']}  ·  general',
                      style: const TextStyle(
                        fontFamily: 'Inter_Regular',
                        color: textGrey,
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              if (isAnnouncement && post['acknowledgementRequired'] == true)
                _acknowledgementButton(post)
              else if (!isAnnouncement)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F0E5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    post['type'].toString().toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Inter_SemiBold',
                      fontSize: 9,
                      color: textDark,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // Post / Announcement Content
          Text(
            post['content'],
            style: const TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 13,
              height: 1.4,
              color: textDark,
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFECEFED)),
          ),

          // Reactions
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: reactions.keys.map((emoji) {
              return InkWell(
                onTap: () {
                  setState(() {
                    reactions[emoji] = (reactions[emoji] ?? 0) + 1;
                  });
                },
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAF9),
                    border: Border.all(color: const Color(0xFFEEF0EF)),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 15)),
                      if ((reactions[emoji] ?? 0) > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '${reactions[emoji]}',
                          style: const TextStyle(
                            fontFamily: 'Inter_Medium',
                            fontSize: 10,
                            color: textGrey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 9),

          // Reaction and Comment Count
          Row(
            children: [
              Expanded(
                child: Text(
                  '${reactions.values.fold<int>(0, (a, b) => a + b)} reactions · ${comments.length} comments',
                  style: const TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 10,
                    color: textGrey,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() => showComments = !showComments);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  showComments ? 'Hide comments' : 'View comments',
                  style: const TextStyle(
                    fontFamily: 'Inter_SemiBold',
                    fontSize: 10,
                    color: primaryDark,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          // Comment Input
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: commentController,
                  style: const TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 12,
                    color: textDark,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Write a comment...',
                    hintStyle: const TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 11,
                      color: textGrey,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: Color(0xFFE8ECEA)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: Color(0xFFE8ECEA)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: () {
                    final value = commentController.text.trim();
                    if (value.isEmpty) return;

                    setState(() {
                      comments.add(value);
                      commentController.clear();
                      showComments = true;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: const Text(
                    'Comment',
                    style: TextStyle(
                      fontFamily: 'Inter_SemiBold',
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Comments
          if (showComments && comments.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...comments.map(
              (comment) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F8F7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  comment,
                  style: const TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 11,
                    color: textDark,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ADD HOLIDAY DIALOG
  void _showAddHolidayDialog() {
    final holidayController = TextEditingController();
    DateTime? selectedDate;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return Dialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add holiday',
                        style: TextStyle(
                          fontFamily: 'Inter_Bold',
                          fontSize: 21,
                          color: textDark,
                        ),
                      ),

                      const SizedBox(height: 20),

                      _dialogLabel('Date'),
                      const SizedBox(height: 8),

                      InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: dialogContext,
                            initialDate: selectedDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );

                          if (date != null) {
                            dialogSetState(() => selectedDate = date);
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 44,
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFFDDE4E1)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedDate == null
                                      ? 'dd/mm/yyyy'
                                      : '${selectedDate!.day.toString().padLeft(2, '0')}/'
                                            '${selectedDate!.month.toString().padLeft(2, '0')}/'
                                            '${selectedDate!.year}',
                                  style: TextStyle(
                                    fontFamily: 'Inter_Regular',
                                    fontSize: 13,
                                    color: selectedDate == null
                                        ? textGrey
                                        : textDark,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: textDark,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 17),

                      _dialogLabel('Name'),
                      const SizedBox(height: 8),

                      SizedBox(
                        height: 44,
                        child: TextField(
                          controller: holidayController,
                          textCapitalization: TextCapitalization.words,
                          style: const TextStyle(
                            fontFamily: 'Inter_Regular',
                            fontSize: 13,
                            color: textDark,
                          ),
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDDE4E1),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDDE4E1),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: primary,
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryDark,
                              side: const BorderSide(color: Color(0xFFDDE4E1)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 17,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                fontFamily: 'Inter_SemiBold',
                                fontSize: 13,
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          ElevatedButton(
                            onPressed: () {
                              final name = holidayController.text.trim();

                              if (name.isEmpty || selectedDate == null) {
                                return;
                              }

                              final date = selectedDate!;
                              const days = [
                                'Monday',
                                'Tuesday',
                                'Wednesday',
                                'Thursday',
                                'Friday',
                                'Saturday',
                                'Sunday',
                              ];

                              setState(() {
                                holidays.add({
                                  'name': name,
                                  'date': date.toIso8601String().substring(
                                    0,
                                    10,
                                  ),
                                  'day': days[date.weekday - 1],
                                });

                                holidays.sort(
                                  (a, b) => a['date']!.compareTo(b['date']!),
                                );
                              });

                              Navigator.pop(dialogContext);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shadowColor: primary.withValues(alpha: 0.2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 19,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: const Text(
                              'Save',
                              style: TextStyle(
                                fontFamily: 'Inter_Bold',
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).then((_) => holidayController.dispose());
  }

  // HOLIDAY LIST
  Widget _holidayList() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.045),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Holidays',
                  style: TextStyle(
                    fontFamily: 'Inter_Bold',
                    fontSize: 16,
                    color: textDark,
                  ),
                ),
              ),
              SizedBox(
                height: 38,
                child: ElevatedButton.icon(
                  onPressed: _showAddHolidayDialog,
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text(
                    'Add holiday',
                    style: TextStyle(
                      fontFamily: 'Inter_SemiBold',
                      fontSize: 12,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Text(
            'Your branch’s holidays and the optional holidays you picked. '
            'Branch-only and optional holidays are managed in Settings → Holidays.',
            style: TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 11,
              height: 1.5,
              color: textGrey,
            ),
          ),

          const SizedBox(height: 16),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Column(
              children: [
                Container(
                  color: const Color(0xFFF3F8F6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          'Date',
                          style: TextStyle(
                            fontFamily: 'Inter_SemiBold',
                            fontSize: 11,
                            color: Color(0xFF53615C),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 7,
                        child: Text(
                          'Holiday',
                          style: TextStyle(
                            fontFamily: 'Inter_SemiBold',
                            fontSize: 11,
                            color: Color(0xFF53615C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                ...holidays.map((holiday) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Color(0xFFECEFED), width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Text(
                            holiday['date'] ?? '',
                            style: const TextStyle(
                              fontFamily: 'Inter_Regular',
                              fontSize: 12,
                              color: textDark,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 7,
                          child: Text(
                            holiday['name'] ?? '',
                            style: const TextStyle(
                              fontFamily: 'Inter_Medium',
                              fontSize: 12,
                              color: textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // EMPTY STATE
  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 55),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.forum_outlined, size: 42, color: Color(0xFF9BAAA5)),
          SizedBox(height: 12),
          Text(
            'Nothing here yet',
            style: TextStyle(
              fontFamily: 'Inter_SemiBold',
              fontSize: 15,
              color: textDark,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Be the first to share something!',
            style: TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 12,
              color: textGrey,
            ),
          ),
        ],
      ),
    );
  }
}

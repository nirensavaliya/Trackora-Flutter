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
    {'name': 'New Year', 'date': '2027-01-01', 'day': 'Friday'},
    {'name': 'Republic Day', 'date': '2027-01-26', 'day': 'Tuesday'},
  ];

  @override
  void dispose() {
    commentController.dispose();
    postController.dispose();
    titleController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // CREATE POST / ANNOUNCEMENT DIALOG
  // --------------------------------------------------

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
                      // Dialog title
                      Text(
                        announcement ? 'New announcement' : 'New post',
                        style: const TextStyle(
                          fontFamily: 'Inter_Bold',
                          fontSize: 21,
                          color: textDark,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Announcement title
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

                      // Post / announcement description
                      TextField(
                        controller: postController,
                        minLines: announcement ? 5 : 5,
                        maxLines: announcement ? 5 : 5,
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

                      // Acknowledgement checkbox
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

                      // Dialog actions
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
                                  'name': 'You',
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

  // --------------------------------------------------
  // DIALOG COMMON WIDGETS
  // --------------------------------------------------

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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 440;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Company Wall',
                          style: TextStyle(
                            fontFamily: 'Inter_Bold',
                            fontSize: 19,
                            color: textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Posts, announcements and holidays — badha employees mate.',
                          style: TextStyle(
                            fontFamily: 'Inter_Regular',
                            fontSize: 11,
                            color: textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (compact) ...[
                const SizedBox(height: 14),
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
              ] else ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _actionButton('New post', Icons.add, () => addPost(false)),
                    const SizedBox(width: 10),
                    _actionButton(
                      'New announcement',
                      Icons.campaign_outlined,
                      () => addPost(true),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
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
                  vertical: 15,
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

  Widget _postCard(Map<String, dynamic> post) {
    final reactions = post['reactions'] as Map<String, int>;
    final comments = post['comments'] as List<String>;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: const Color(0xFFE3F3ED),
                child: Text(
                  post['initial'],
                  style: const TextStyle(
                    fontFamily: 'Inter_Bold',
                    color: primaryDark,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['name'],
                      style: const TextStyle(
                        fontFamily: 'Inter_SemiBold',
                        color: textDark,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      post['date'],
                      style: const TextStyle(
                        fontFamily: 'Inter_Regular',
                        color: textGrey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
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
          const SizedBox(height: 16),
          Text(
            post['content'],
            style: const TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 14,
              height: 1.5,
              color: textDark,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(height: 1, color: Color(0xFFECEFED)),
          ),
          Wrap(
            spacing: 7,
            runSpacing: 7,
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
                    horizontal: 9,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAF9),
                    border: Border.all(color: const Color(0xFFEEF0EF)),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 17)),
                      if (reactions[emoji]! > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '${reactions[emoji]}',
                          style: const TextStyle(fontSize: 10, color: textGrey),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${reactions.values.fold<int>(0, (a, b) => a + b)} reactions · ${comments.length} comments',
                  style: const TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 11,
                    color: textGrey,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() => showComments = !showComments);
                },
                child: Text(
                  showComments ? 'Hide comments' : 'View comments',
                  style: const TextStyle(
                    fontFamily: 'Inter_SemiBold',
                    fontSize: 11,
                    color: primaryDark,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: commentController,
                  decoration: InputDecoration(
                    hintText: 'Write a comment...',
                    hintStyle: const TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 13,
                      color: textGrey,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(color: Color(0xFFE8ECEA)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(color: Color(0xFFE8ECEA)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(color: primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Comment',
                  style: TextStyle(fontFamily: 'Inter_SemiBold', fontSize: 11),
                ),
              ),
            ],
          ),
          if (showComments) ...[
            const SizedBox(height: 12),
            ...comments.map(
              (comment) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 7),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F8F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  comment,
                  style: const TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 12,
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

  Widget _holidayList() {
    return Column(
      children: holidays.map((holiday) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F3ED),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.event_rounded, color: primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      holiday['name']!,
                      style: const TextStyle(
                        fontFamily: 'Inter_SemiBold',
                        fontSize: 14,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${holiday['date']} · ${holiday['day']}',
                      style: const TextStyle(
                        fontFamily: 'Inter_Regular',
                        fontSize: 11,
                        color: textGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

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

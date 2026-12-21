import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/screens/wall/provider/wall_provider.dart';
import 'package:trackora/screens/wall/widgets/comment_section.dart';
import 'package:trackora/screens/wall/widgets/reaction_bar.dart';

import '../../core/storage/local_storage.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../data/models/holiday_model.dart';
import '../../data/models/post_model.dart';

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
  static const double _actionsWidth = 76;


  final commentController = TextEditingController();
  final postController = TextEditingController();
  final titleController = TextEditingController();

  final List<PostModel> posts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WallProvider>().getPosts();
    });
  }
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
    final data = _loginData();

    final user = data['user'];

    final role = user is Map
        ? user['role']
        : null;

    return (role ?? data['userType'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
  }

  bool get _canManageWall {
    return _userRole == 'admin' || _userRole == 'hr';
  }

  @override
  void dispose() {
    commentController.dispose();
    postController.dispose();
    titleController.dispose();
    super.dispose();
  }

  // CREATE POST / ANNOUNCEMENT DIALOG
  void addPost(bool announcement) {

    if (!_canManageWall) return;

    postController.clear();
    titleController.clear();

    bool acknowledgementRequired = false;
    bool saving = false;

    final wall = context.read<WallProvider>();
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            Future<void> publish() async {
              final content = postController.text.trim();
              final title = titleController.text.trim();

              if (content.isEmpty) return;
              if (announcement && title.isEmpty) return;

              // New post: send to the API
              if (!announcement) {
                dialogSetState(() => saving = true);
                try {
                  await wall.createPost(content: content);
                  if (mounted) setState(() => selectedTab = 0);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } catch (e) {
                  if (dialogContext.mounted) {
                    dialogSetState(() => saving = false);
                  }
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        e.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                }
                return;
              }

              setState(() {
                posts.insert(
                  0,
                  PostModel(
                    name: 'Gelai Admin',
                    date: DateTime.now().toString().substring(0, 10),
                    title: title,
                    content: content,
                    type: 'announcement',
                    acknowledgementRequired: acknowledgementRequired,
                  ),
                );

                selectedTab = 1;
              });

              Navigator.pop(dialogContext);
            }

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
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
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
                            onPressed: saving ? null : publish,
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
                            child: Text(
                              saving ? 'Publishing...' : 'Publish',
                              style: const TextStyle(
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
    final wall = context.watch<WallProvider>();
    final isPostsTab = selectedTab == 0;
    final List<PostModel> visiblePosts =
    isPostsTab ? wall.posts : posts;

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
              if (selectedTab == 2)
                _holidayList()
              else ...[
                if (isPostsTab && wall.isPostsLoading)
                  const LinearProgressIndicator(color: primary),
                if (isPostsTab && wall.postsError != null)
                  TextButton(
                    onPressed: wall.getPosts,
                    child: Text('${wall.postsError} · Retry'),
                  ),
                for (final post in visiblePosts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _postCard(post),
                  ),
                if (visiblePosts.isEmpty &&
                    !(isPostsTab &&
                        (wall.isPostsLoading || wall.postsError != null)))
                  _emptyState(),
              ],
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
          if (_canManageWall) ...[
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
  Widget _acknowledgementButton(PostModel post) {
    if (post.acknowledged) {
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
            post.acknowledged = true;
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
          style: TextStyle(
            fontFamily: 'Inter_SemiBold',
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  // POST / ANNOUNCEMENT CARD
  Widget _postCard(PostModel post) {
    final isAnnouncement = post.type == 'announcement';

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
                  post.initial.isEmpty ? 'U' : post.initial,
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
                    if (isAnnouncement && post.title.isNotEmpty)
                      Text(
                        post.title,
                        style: const TextStyle(
                          fontFamily: 'Inter_Bold',
                          fontSize: 15,
                          color: textDark,
                        ),
                      ),

                    if (!isAnnouncement)
                      Text(
                        post.name,
                        style: const TextStyle(
                          fontFamily: 'Inter_SemiBold',
                          color: textDark,
                          fontSize: 13,
                        ),
                      ),

                    Text(
                      '${post.name}  ${post.date}',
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

              if (isAnnouncement && post.acknowledgementRequired)
                _acknowledgementButton(post)
              else if (!isAnnouncement)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F0E5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    post.type.toUpperCase(),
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

          // Content
          Text(
            post.content,
            style: const TextStyle(
              fontFamily: 'Inter_Regular',
              fontSize: 13,
              height: 1.4,
              color: textDark,
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              height: 1,
              color: Color(0xFFECEFED),
            ),
          ),

          // Reactions
          ReactionBar(
            key: ValueKey(
              'reactions-${post.id.isNotEmpty ? post.id : identityHashCode(post)}',
            ),
            postId: post.id,
            localCounts: post.reactions,
          ),

          const SizedBox(height: 9),

          // Comments
          CommentSection(
            key: ValueKey(
              post.id.isNotEmpty ? post.id : identityHashCode(post),
            ),
            postId: post.id,
          ),
        ],
      ),
    );
  }

  // ADD / EDIT HOLIDAY DIALOG
  void _showHolidayDialog({HolidayModel? holiday}) {

    if (!_canManageWall) return;

    final isEdit = holiday != null;
    final holidayController = TextEditingController(text: holiday?.name ?? '');
    DateTime? selectedDate = holiday == null
        ? null
        : DateTime.tryParse(holiday.date.split('T').first);
    bool saving = false;
    String? dialogError;

    final wallProvider = context.read<WallProvider>();

    showDialog(
      context: context,
      barrierDismissible: false,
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
                      Text(
                        isEdit ? 'Edit holiday' : 'Add holiday',
                        style: const TextStyle(
                          fontFamily: 'Inter_Bold',
                          fontSize: 21,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _dialogLabel('Date'),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: saving
                            ? null
                            : () async {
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
                          enabled: !saving,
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
                              borderSide:
                              const BorderSide(color: Color(0xFFDDE4E1)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                              const BorderSide(color: Color(0xFFDDE4E1)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                              const BorderSide(color: primary, width: 1.2),
                            ),
                          ),
                        ),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          dialogError!,
                          style: const TextStyle(
                            fontFamily: 'Inter_Regular',
                            fontSize: 12,
                            color: Colors.red,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: saving
                                ? null
                                : () => Navigator.pop(dialogContext),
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
                            onPressed: saving
                                ? null
                                : () async {
                              final name = holidayController.text.trim();

                              if (name.isEmpty || selectedDate == null) {
                                dialogSetState(() {
                                  dialogError =
                                  'Please select a date and enter a name';
                                });
                                return;
                              }

                              dialogSetState(() {
                                saving = true;
                                dialogError = null;
                              });

                              try {
                                final d = selectedDate!;
                                final dateStr =
                                    '${d.year.toString().padLeft(4, '0')}-'
                                    '${d.month.toString().padLeft(2, '0')}-'
                                    '${d.day.toString().padLeft(2, '0')}';

                                if (isEdit) {
                                  await wallProvider.updateHoliday(
                                    holiday.id,
                                    date: dateStr,
                                    name: name,
                                  );
                                } else {
                                  await wallProvider.addHoliday(
                                    date: dateStr,
                                    name: name,
                                  );
                                }

                                if (dialogContext.mounted) {
                                  Navigator.pop(dialogContext);
                                }
                              } catch (e) {
                                dialogSetState(() {
                                  saving = false;
                                  dialogError = e
                                      .toString()
                                      .replaceFirst('Exception: ', '');
                                });
                              }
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
                            child: saving
                                ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : Text(
                              isEdit ? 'Update' : 'Save',
                              style: const TextStyle(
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
    );
  }

  // DELETE CONFIRMATION
  Future<void> _confirmDeleteHoliday(HolidayModel h) async {
    if (!_canManageWall) return;


    final wallProvider = context.read<WallProvider>();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete holiday?',
          style: TextStyle(fontFamily: 'Inter_Bold', fontSize: 17),
        ),
        content: Text(
          'Delete "${h.name}" (${h.date})?',
          style: const TextStyle(fontFamily: 'Inter_Regular', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await wallProvider.deleteHoliday(h.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  // HOLIDAY LIST

  Widget _iconAction({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }

  Widget _holidayList() {
    final wall = context.watch<WallProvider>();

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
              if (_canManageWall)
                GestureDetector(
                  onTap: () => _showHolidayDialog(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Text(
                      'Add Holiday',
                      style: TextStyle(
                        fontFamily: 'Inter_SemiBold',
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          if (wall.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: CircularProgressIndicator(color: primary)),
            )
          else if (wall.error != null)
            Center(
              child: Column(
                children: [
                  Text(
                    wall.error!,
                    style: const TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 12,
                      color: textGrey,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.read<WallProvider>().getHolidays(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          else if (wall.holidays.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No holidays found',
                    style: TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 12,
                      color: textGrey,
                    ),
                  ),
                ),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  children: [
                    // Header
                    Container(
                      color: const Color(0xFFF3F8F6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Expanded(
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
                          const Expanded(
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
                          if (_canManageWall)
                            const SizedBox(
                              width: _actionsWidth,
                              child: Text(
                                'Actions',
                                textAlign: TextAlign.right,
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

                    // Rows
                    ...wall.holidays.map(
                          (h) => Container(
                        key: ValueKey(h.id),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: Color(0xFFECEFED),
                              width: 0.8,
                            ),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                h.date,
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
                                h.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Inter_Medium',
                                  fontSize: 12,
                                  color: textDark,
                                ),
                              ),
                            ),
                            if (_canManageWall)
                              SizedBox(
                                width: _actionsWidth,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    _iconAction(
                                      icon: Icons.edit_outlined,
                                      color: primary,
                                      tooltip: 'Edit',
                                      onTap: () => _showHolidayDialog(holiday: h),
                                    ),
                                    const SizedBox(width: 8),
                                    _iconAction(
                                      icon: Icons.delete_outline,
                                      color: Colors.red,
                                      tooltip: 'Delete',
                                      onTap: () => _confirmDeleteHoliday(h),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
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

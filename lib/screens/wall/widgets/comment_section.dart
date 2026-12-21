import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/comment_model.dart';
import '../provider/wall_provider.dart';
import '../../../core/constants/app_colors.dart';

class CommentSection extends StatefulWidget {
  const CommentSection({super.key, required this.postId});

  // Empty for local announcements: their comments stay on the device.
  final String postId;

  @override
  State<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<CommentSection> {
  static const Color primary = AppColors.appColor;
  static const Color lightPrimary = AppColors.backgroundColor;
  static const Color textDark = AppColors.textDark;
  static const Color textGrey = AppColors.textGrey;
  static const Color borderColor = AppColors.progressTrack;

  final _controller = TextEditingController();

  List<CommentModel> _comments = [];
  bool _show = false;
  bool _loading = false;
  bool _sending = false;
  bool _loaded = false;
  String? _error;

  bool get _isLocal => widget.postId.isEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isLocal || _loading) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final comments = await context.read<WallProvider>().getComments(
        widget.postId,
      );

      if (!mounted) return;

      setState(() {
        _comments = comments;
        _loaded = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _add() async {
    final text = _controller.text.trim();

    if (text.isEmpty || _sending) return;

    if (_isLocal) {
      setState(() {
        _comments.add(CommentModel(content: text, actionBy: 'You'));
        _controller.clear();
        _show = true;
        _loaded = true;
      });
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      await context.read<WallProvider>().addComment(
        postId: widget.postId,
        content: text,
      );

      if (!mounted) return;

      _controller.clear();
      setState(() => _show = true);

      await _load();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  void _toggle() {
    setState(() => _show = !_show);

    if (_show && !_loaded) {
      _load();
    }
  }

  String _plain(dynamic html) => (html ?? '')
      .toString()
      .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .trim();

  Widget _tile(CommentModel c, {double indent = 0}) {
    final displayName = c.actionBy;
    final initial = displayName[0].toUpperCase();
    final content = c.content;

    return Padding(
      padding: EdgeInsets.only(bottom: 10, left: indent),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar outside the comment card
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: lightPrimary,
              shape: BoxShape.circle,
              border: Border.all(
                color: primary.withValues(alpha: 0.10),
                width: 1,
              ),
            ),
            child: Text(
              initial,
              style: const TextStyle(
                fontFamily: 'Inter_SemiBold',
                fontSize: 12,
                color: primary,
              ),
            ),
          ),

          const SizedBox(width: 9),

          // Comment card
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.pageBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE5EEEB),
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter_SemiBold',
                      fontSize: 11.5,
                      color: textDark,
                      height: 1.3,
                    ),
                  ),
                  Text(
                    content,
                    style: const TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 11.5,
                      height: 1.5,
                      color: Color(0xFF65716C),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentInput() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Comment input field
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: borderColor,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textDark.withValues(alpha: 0.035),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _controller,
              enabled: !_sending,
              onSubmitted: (_) => _add(),
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(
                fontFamily: 'Inter_Regular',
                fontSize: 12,
                height: 1.4,
                color: textDark,
              ),
              decoration: const InputDecoration(
                hintText: 'Write a comment...',
                hintStyle: TextStyle(
                  fontFamily: 'Inter_Regular',
                  fontSize: 11.5,
                  color: textGrey,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 9),
              ),
            ),
          ),
        ),

        const SizedBox(width: 9),

        // Separate Send button
        GestureDetector(
          onTap: _sending ? null : _add,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 43,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: 0.20),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: _sending
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: Colors.white,
              ),
            )
                : const Text(
              'Send',
              style: TextStyle(
                fontFamily: 'Inter_SemiBold',
                fontSize: 12,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = _loaded || _isLocal ? '${_comments.length}' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // View comments – pill style, right aligned
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: _toggle,
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: lightPrimary,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: primary.withValues(alpha: 0.10),
                  width: 0.5,
                ),
              ),
              child: Text(
                _show ? 'Hide comments' : 'View comments',
                style: const TextStyle(
                  fontFamily: 'Inter_SemiBold',
                  fontSize: 10.5,
                  color: primary,
                ),
              ),
            ),
          ),
        ),

        if (_show) ...[
          const SizedBox(height: 7),

          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: primary,
                  ),
                ),
              ),
            ),

          if (_error != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F3),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFD66A5C),
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        fontFamily: 'Inter_Regular',
                        fontSize: 10,
                        color: Color(0xFF9C5147),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _load,
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        fontFamily: 'Inter_SemiBold',
                        fontSize: 10,
                        color: primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          if (!_loading && _error == null && _comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 13),
              child: Center(
                child: Text(
                  'No comments yet. Be the first to comment!',
                  style: TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 10.5,
                    color: textGrey,
                  ),
                ),
              ),
            ),

          for (final c in _comments) ...[
            _tile(c),
            for (final r in c.replies) _tile(r, indent: 18),
          ],
        ],
        const SizedBox(height: 7),
        // Comment input – first line
        _commentInput(),
      ],
    );
  }
}
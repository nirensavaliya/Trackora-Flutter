import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/reaction_model.dart';
import '../provider/wall_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class ReactionBar extends StatefulWidget {
  const ReactionBar({
    super.key,
    required this.postId,
    required this.localCounts,
    this.isAnnouncement = false,
  });

  final String postId;
  final Map<String, int> localCounts;
  final bool isAnnouncement;

  @override
  State<ReactionBar> createState() => _ReactionBarState();
}

class _ReactionBarState extends State<ReactionBar> {
  // Emoji -> API reaction_type.
  // 'love' and 'thinking' are assumed: check them against your backend.
  static const Map<String, String> _types = {
    '👍': 'like',
    '❤️': 'love',
    '😂': 'laugh',
    '👏': 'clap',
    '💡': 'insightful',
    '🤔': 'thinking',
  };

  List<ReactionModel> _reactions = [];

  bool _sending = false;

  bool get _isLocal => widget.postId.isEmpty;

  @override
  void initState() {
    super.initState();
    if (!_isLocal) _load();
  }

  Future<void> _load() async {
    try {
      final list = await context.read<WallProvider>().getReactions(
        widget.postId,
        isAnnouncement: widget.isAnnouncement,
      );
      if (mounted) setState(() => _reactions = list);
    } catch (e) {
      debugPrint('REACTIONS ERROR: $e');
    }
  }

  Future<void> _react(String emoji) async {
    if (_isLocal) {
      setState(() {
        widget.localCounts[emoji] = (widget.localCounts[emoji] ?? 0) + 1;
      });
      return;
    }

    if (_sending) return;
    setState(() => _sending = true);

    try {
      await context.read<WallProvider>().addReaction(
        postId: widget.postId,
        type: _types[emoji]!,
        isAnnouncement: widget.isAnnouncement,
      );
      // Reload so the counts always match the server.
      if (mounted) await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Announcements: first 3 only. Posts: all 6.
    final entries = widget.isAnnouncement
        ? _types.entries.take(3)
        : _types.entries;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: entries.map((entry) {
        final matches = _reactions.where((r) => r.type == entry.value).toList();

        final count = _isLocal
            ? widget.localCounts[entry.key] ?? 0
            : matches.length;

        final chip = InkWell(
          onTap: _sending ? null : () => _react(entry.key),
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAF9),
              border: Border.all(color: const Color(0xFFEEF0EF)),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(entry.key, style: const TextStyle(fontSize: 15)),
                if (count > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontFamily: FontFamily.poppinsMedium,
                      fontSize: 10,
                      color: Color(0xFF78827F),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );

        if (matches.isEmpty) return chip;

        // Long press shows who reacted.
        return Tooltip(
          message: matches.map((r) => r.actionBy).join('\n'),
          child: chip,
        );
      }).toList(),
    );
  }
}

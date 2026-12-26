import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/helpdesk_ticket.dart';
import '../providers/helpdesk_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class TicketComments extends StatefulWidget {
  const TicketComments({
    super.key,
    required this.ticketId,
    this.canPostInternal = false,
    this.closed = false,
  });

  final String ticketId;
  final bool canPostInternal;
  final bool closed; // closed ticket: read-only comments

  @override
  State<TicketComments> createState() => _TicketCommentsState();
}

class _TicketCommentsState extends State<TicketComments> {
  static const Color _primary = Color(0xFF246F63);
  static const Color _border = Color(0xFFE1E8E5);
  static const Color _grey = Color(0xFF747E7B);
  static const Color _red = Color(0xFFB42318);

  final _controller = TextEditingController();
  List<HelpdeskComment> _comments = [];

  bool _loading = true;
  bool _sending = false;
  bool _internal = false;
  String? _loadError;
  String? _sendError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> _load() async {
    try {
      final list = await context.read<HelpdeskProvider>().loadComments(
        widget.ticketId,
      );
      if (!mounted) return;
      setState(() {
        _comments = list;
        _loadError = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = _message(e);
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (_sending || _loading || text.isEmpty) return;

    setState(() {
      _sending = true;
      _sendError = null;
    });

    try {
      await context.read<HelpdeskProvider>().addComment(
        widget.ticketId,
        body: text,
        internal: widget.canPostInternal && _internal,
      );
      if (!mounted) return;
      _controller.clear();
      await _load(); // reload to get authorName
    } catch (e) {
      if (mounted) setState(() => _sendError = _message(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _time(DateTime? d) {
    if (d == null) return '';
    final l = MaterialLocalizations.of(context);
    return '${l.formatShortDate(d)}, '
        '${l.formatTimeOfDay(TimeOfDay.fromDateTime(d))}';
  }

  Widget _commentTile(HelpdeskComment c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.internal ? const Color(0xFFFFF0D9) : const Color(0xFFF6F9F8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            c.internal ? '${c.authorName} · Internal note' : c.authorName,
            style: const TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 11,
              color: _primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(c.body, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            _time(c.createdAt),
            style: const TextStyle(fontSize: 10, color: _grey),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _outline(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Comments',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 12),
        ),
        const SizedBox(height: 8),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Center(child: CircularProgressIndicator(color: _primary)),
          )
        else if (_loadError != null) ...[
          Text(_loadError!, style: const TextStyle(fontSize: 12, color: _red)),
          TextButton(
            onPressed: () {
              setState(() => _loading = true);
              _load();
            },
            child: const Text('Retry'),
          ),
        ] else if (_comments.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'No comments yet',
              style: TextStyle(fontSize: 12, color: _grey),
            ),
          ),
        ..._comments.map(_commentTile),
        if (!widget.closed) ...[
          TextField(
            controller: _controller,
            enabled: !_sending,
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Write a comment...',
              enabledBorder: _outline(_border),
              disabledBorder: _outline(_border),
              focusedBorder: _outline(_primary),
            ),
          ),
          if (widget.canPostInternal)
            CheckboxListTile(
              value: _internal,
              dense: true,
              activeColor: _primary,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Internal note (employee cannot see)'),
              onChanged: _sending
                  ? null
                  : (v) => setState(() => _internal = v ?? false),
            ),
          if (_sendError != null)
            Text(
              _sendError!,
              style: const TextStyle(fontSize: 12, color: _red),
            ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _sending || _loading ? null : _send,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _primary.withValues(alpha: 0.5),
              disabledForegroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              _sending ? 'Sending...' : 'Send',
              style: const TextStyle(fontFamily: FontFamily.poppinsSemiBold),
            ),
          ),
        ],
      ],
    );
  }
}

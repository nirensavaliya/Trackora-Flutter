import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/helpdesk_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class TicketRespond extends StatefulWidget {
  const TicketRespond({
    super.key,
    required this.ticketId,
    required this.onStatusChanged,
  });

  final String ticketId;
  final VoidCallback onStatusChanged; // after close / reopen

  @override
  State<TicketRespond> createState() => _TicketRespondState();
}

class _TicketRespondState extends State<TicketRespond> {
  static const Color _primary = Color(0xFF246F63);
  static const Color _border = Color(0xFFE1E8E5);
  static const Color _red = Color(0xFFB42318);

  bool _isOwner = false;
  String _status = '';
  int? _rating;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> _load() async {
    try {
      final data = await context.read<HelpdeskProvider>().loadTicketState(
        widget.ticketId,
      );
      if (!mounted) return;
      setState(() {
        _isOwner = data['isOwner'] == true;
        _status = data['status']?.toString() ?? '';
        _rating = (data['rating'] as num?)?.toInt();
      });
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  Future<void> _respond(String action, {int? rating}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await context.read<HelpdeskProvider>().respondTicket(
        widget.ticketId,
        action: action,
        rating: rating,
      );
      if (!mounted) return;
      if (action == 'rate') {
        setState(() => _rating = rating);
      } else {
        widget.onStatusChanged();
        return;
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }

    if (mounted) setState(() => _busy = false);
  }

  Widget _button(String label, VoidCallback onTap, {bool filled = false}) {
    return OutlinedButton(
      onPressed: _busy ? null : onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: filled ? _primary : Colors.white,
        foregroundColor: filled ? Colors.white : _primary,
        side: BorderSide(color: filled ? _primary : _border),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: FontFamily.poppinsSemiBold,
          fontSize: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolved = _status == 'RESOLVED';
    final closed = _status == 'CLOSED';

    // Owner only: close/reopen when RESOLVED, rating when RESOLVED or CLOSED
    if (!_isOwner || (!resolved && !closed)) {
      return _error == null
          ? const SizedBox.shrink()
          : Text(_error!, style: const TextStyle(fontSize: 12, color: _red));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (resolved) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _button(
                'It is solved: close',
                () => _respond('close'),
                filled: true,
              ),
              _button('Not solved: reopen', () => _respond('reopen')),
            ],
          ),
        ],
        const SizedBox(height: 10),
        if (_rating != null)
          Text('Rated $_rating★', style: const TextStyle(fontSize: 13))
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Rate:', style: TextStyle(fontSize: 12)),
              for (var i = 1; i <= 5; i++)
                _button('$i★', () => _respond('rate', rating: i)),
            ],
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: _red),
            ),
          ),
      ],
    );
  }
}

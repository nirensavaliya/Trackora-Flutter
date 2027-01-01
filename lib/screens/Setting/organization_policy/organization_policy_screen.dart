import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../Provider/organization_policy_provider.dart';

const _teal = Color(0xFF006D64);
const _edge = Color(0xFF96D3CA);
const _background = Color(0xFFEAF7F5);

// Keys that never appear as detail lines.
const _hidden = {'id', 'name', 'action_by', 'action_at', 'has_no_end_date'};

String _label(String key) {
  final words = key.replaceAll('_', ' ');
  return words.isEmpty ? '' : words[0].toUpperCase() + words.substring(1);
}

/// Turns any API value into text, or null when there is nothing to show.
String? _text(dynamic v) {
  if (v == null) return null;
  if (v is bool) return v ? 'Yes' : 'No';
  if (v is Map) {
    // reporting_manager.name arrives as {} when unset.
    final named = _text(v['name'] ?? v['full_name']);
    if (named != null) return named;
    return _text([v['first_name'], v['last_name']]);
  }
  if (v is List) {
    final s = v.map(_text).whereType<String>().join(' ');
    return s.isEmpty ? null : s;
  }
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

List<String> _lines(Map item) {
  final from = _text(item['effective_from']);
  final to = _text(item['effective_to']);
  final start = _text(item['shift_start']);
  final end = _text(item['shift_end']);
  const handled = {
    'effective_from', 'effective_to', 'shift_start', 'shift_end', //
  };
  return [
    if (start != null && end != null) 'Timing $start to $end',
    if (from != null) 'From $from${to == null ? '' : ' to $to'}',
    for (final e in item.entries)
      if (!_hidden.contains(e.key) &&
          !handled.contains(e.key) &&
          _text(e.value) != null)
        '${_label(e.key.toString())}: ${_text(e.value)}',
    if (_text(item['action_by']) != null)
      'Changed by ${_text(item['action_by'])}',
    if (_text(item['action_at']) != null)
      'Changed on ${_text(item['action_at'])}',
  ];
}

class OrganizationPolicyScreen extends StatelessWidget {
  const OrganizationPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) =>
        OrganizationPolicyProvider()..select(OrgSection.organisation),
    child: const _DetailsView(),
  );
}

class _DetailsView extends StatelessWidget {
  const _DetailsView();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<OrganizationPolicyProvider>();
    final section = p.selected;
    return Scaffold(
      backgroundColor: _background,
      appBar: WorkforceAppBar(
        title: 'Organisation and policies',
        onTap: null,
        showAction: false,
        decorated: true,
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                for (final s in OrgSection.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.label),
                      selected: s == section,
                      showCheckmark: false,
                      selectedColor: _teal,
                      backgroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      labelStyle: TextStyle(
                        color: s == section ? Colors.white : Colors.black87,
                      ),
                      onSelected: (_) => p.select(s),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => p.fetchDetails(section),
              child: _body(p, section),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(OrganizationPolicyProvider p, OrgSection section) {
    final state = p.details(section);
    if (state.loading && state.data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final data = state.data is Map ? state.data as Map : const {};
    return ListView(
      key: ValueKey(section),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      children: [
        if (state.error != null) ...[
          Text(state.error!, textAlign: TextAlign.center),
          TextButton(
            onPressed: () => p.fetchDetails(section),
            child: const Text('Try again'),
          ),
        ] else if (data.isEmpty)
          const Text('No details yet', textAlign: TextAlign.center),
        for (final e in data.entries)
          if (e.value is Map)
            _InfoCard(
              label: _label(e.key.toString()),
              value: _text((e.value as Map)['name']) ?? 'Not set',
              lines: _lines(e.value as Map),
            )
          else
            _InfoCard(
              label: _label(e.key.toString()),
              value: _text(e.value) ?? 'Not set',
            ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.label,
    required this.value,
    this.lines = const [],
  });

  final String label;
  final String value;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: _edge, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: text.labelSmall?.copyWith(color: Colors.black54),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(line, style: text.bodySmall),
              ),
          ],
        ),
      ),
    );
  }
}

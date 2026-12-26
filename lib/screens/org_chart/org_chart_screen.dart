import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/org_chart_model.dart';
import 'package:trackora/screens/org_chart/providers/org_chart_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class OrgChartScreen extends StatefulWidget {
  /// Login employee ki id, us card par "You" dikhega
  final String? currentUserId;

  const OrgChartScreen({super.key, this.currentUserId});

  @override
  State<OrgChartScreen> createState() => _OrgChartScreenState();
}

class _OrgChartScreenState extends State<OrgChartScreen> {
  static const double _indent = 18;
  static const _avatarColors = [
    Color(0xFF1C6FB5),
    Color(0xFFC0582B),
    Color(0xFF1E8A62),
    Color(0xFF6C5FC7),
  ];

  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = context.read<OrgChartProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.title,
  }) => TextStyle(
    fontFamily: FontFamily.interFor(weight),
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrgChartProvider>();
    final searching = provider.query.trim().isNotEmpty;
    final rows = searching ? const <OrgRow>[] : provider.rows;
    final results = searching
        ? provider.searchResults
        : const <MapEntry<OrgNode, String?>>[];
    final count = searching ? results.length : rows.length;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: const WorkforceAppBar(
        title: 'Org chart',
        showAction: false,
        onTap: null,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _header(provider),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.appColor,
                  onRefresh: () async {
                    _searchController.clear();
                    await provider.load();
                  },
                  child: count == 0
                      ? _emptyState(provider)
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: count,
                          itemBuilder: (_, index) {
                            if (searching) {
                              final result = results[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _card(
                                  provider,
                                  result.key,
                                  manager: result.value,
                                  searching: true,
                                ),
                              );
                            }
                            return _treeRow(provider, rows[index]);
                          },
                        ),
                ),
              ),
            ],
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  Widget _header(OrgChartProvider provider) {
    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 17),
        label: Text(
          label,
          style: _text(12, weight: FontWeight.w800, color: AppColors.appColor),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.appColor,
          backgroundColor: Colors.white,
          side: BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${provider.totalPeople} people · ${provider.roots.length} at the top',
            style: _text(12, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            onChanged: provider.search,
            style: _text(13),
            decoration: InputDecoration(
              hintText: 'Find a person',
              hintStyle: _text(13, color: AppColors.muted),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: provider.query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        provider.search('');
                      },
                    ),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.appColor),
              ),
            ),
          ),
          if (provider.query.isEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                action(
                  Icons.unfold_more_rounded,
                  'Expand all',
                  provider.expandAll,
                ),
                const SizedBox(width: 10),
                action(
                  Icons.unfold_less_rounded,
                  'Collapse all',
                  provider.collapseAll,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyState(OrgChartProvider provider) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        if (!provider.isLoading) ...[
          Text(
            provider.errorMessage ?? 'No person found',
            textAlign: TextAlign.center,
            style: _text(13, color: AppColors.muted),
          ),
          if (provider.errorMessage != null)
            TextButton(onPressed: provider.load, child: const Text('Retry')),
        ],
      ],
    );
  }

  Widget _treeRow(OrgChartProvider provider, OrgRow row) {
    return CustomPaint(
      painter: _TreeLinePainter(
        guides: row.guides,
        indent: _indent,
        color: AppColors.appColor.withValues(alpha: 0.25),
      ),
      child: Padding(
        padding: EdgeInsets.only(left: row.depth * _indent, bottom: 10),
        child: _card(provider, row.node),
      ),
    );
  }

  Widget _card(
    OrgChartProvider provider,
    OrgNode node, {
    String? manager,
    bool searching = false,
  }) {
    final isMe = node.id == widget.currentUserId;
    final canToggle = !searching && node.children.isNotEmpty;
    final expanded = provider.isExpanded(node.id);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isMe ? AppColors.appColor : AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: canToggle ? () => provider.toggle(node.id) : null,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              _avatar(node),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            node.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _text(13, weight: FontWeight.w800),
                          ),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.appColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'You',
                              style: _text(
                                9,
                                weight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (node.subtitle.isNotEmpty)
                      Text(
                        node.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(11, color: AppColors.muted),
                      ),
                    Text(
                      [
                        node.branch,
                        node.employeeCode,
                      ].where((e) => e != null && e.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _text(10, color: AppColors.muted),
                    ),
                    if (manager != null)
                      Text(
                        'Reports to $manager',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(
                          10,
                          weight: FontWeight.w700,
                          color: AppColors.appColor,
                        ),
                      ),
                  ],
                ),
              ),
              if (canToggle) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 5, 4, 5),
                  decoration: BoxDecoration(
                    color: AppColors.appColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.group_outlined,
                        size: 14,
                        color: AppColors.appColor,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${node.totalReports}',
                        style: _text(
                          11,
                          weight: FontWeight.w800,
                          color: AppColors.appColor,
                        ),
                      ),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.appColor,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatar(OrgNode node) {
    final color = _avatarColors[node.name.length % _avatarColors.length];
    final fallback = Container(
      color: color.withValues(alpha: 0.12),
      alignment: Alignment.center,
      child: Text(
        node.initials,
        style: _text(13, weight: FontWeight.w800, color: color),
      ),
    );
    final url = node.avatar;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 40,
        height: 40,
        child: url == null || url.isEmpty
            ? fallback
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

/// Parent se child tak ki tree lines
class _TreeLinePainter extends CustomPainter {
  final List<bool> guides;
  final double indent;
  final Color color;

  _TreeLinePainter({
    required this.guides,
    required this.indent,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    const elbow = 30.0;

    for (var i = 0; i < guides.length; i++) {
      final x = i * indent + 8;
      final isOwn = i == guides.length - 1;
      if (isOwn) {
        canvas.drawLine(
          Offset(x, 0),
          Offset(x, guides[i] ? size.height : elbow),
          paint,
        );
        canvas.drawLine(
          Offset(x, elbow),
          Offset((i + 1) * indent, elbow),
          paint,
        );
      } else if (guides[i]) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TreeLinePainter old) =>
      !listEquals(old.guides, guides) || old.color != color;
}

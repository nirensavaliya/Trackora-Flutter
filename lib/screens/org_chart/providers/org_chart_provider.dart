import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/org_chart_model.dart';

/// List me dikhne wali ek row
class OrgRow {
  final OrgNode node;
  final int depth;
  final List<bool> guides; // har level par neeche aur sibling hai ya nahi

  const OrgRow(this.node, this.depth, this.guides);
}

class OrgChartProvider extends ChangeNotifier {
  bool isLoading = false;
  String? errorMessage;
  String query = '';

  List<OrgNode> roots = [];
  final Set<String> _expanded = {};
  int _request = 0;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  int get totalPeople =>
      roots.fold(0, (sum, node) => sum + 1 + node.totalReports);

  bool isExpanded(String id) => _expanded.contains(id);

  /// Sirf khuli hui branches ki rows
  List<OrgRow> get rows {
    final result = <OrgRow>[];
    void walk(List<OrgNode> nodes, int depth, List<bool> guides) {
      for (var i = 0; i < nodes.length; i++) {
        final node = nodes[i];
        final next = depth == 0
            ? <bool>[]
            : <bool>[...guides, i < nodes.length - 1];
        result.add(OrgRow(node, depth, next));
        if (_expanded.contains(node.id)) {
          walk(node.children, depth + 1, next);
        }
      }
    }

    walk(roots, 0, const []);
    return result;
  }

  /// Search result, saath me manager ka naam
  List<MapEntry<OrgNode, String?>> get searchResults {
    final text = query.trim().toLowerCase();
    final result = <MapEntry<OrgNode, String?>>[];
    void walk(List<OrgNode> nodes, String? manager) {
      for (final node in nodes) {
        final value = '${node.name} ${node.employeeCode} ${node.subtitle}'
            .toLowerCase();
        if (value.contains(text)) result.add(MapEntry(node, manager));
        walk(node.children, node.name);
      }
    }

    walk(roots, null);
    return result;
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void toggle(String id) {
    if (!_expanded.remove(id)) _expanded.add(id);
    notifyListeners();
  }

  void expandAll() {
    void walk(List<OrgNode> nodes) {
      for (final node in nodes) {
        if (node.children.isNotEmpty) _expanded.add(node.id);
        walk(node.children);
      }
    }

    walk(roots);
    notifyListeners();
  }

  void collapseAll() {
    _expanded.clear();
    notifyListeners();
  }

  void reset() {
    _request++;
    roots = [];
    _expanded.clear();
    query = '';
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }

  Future<void> load() async {
    final headers = _headers;
    if (headers == null) {
      errorMessage = 'Please login again';
      notifyListeners();
      return;
    }

    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    query = '';
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.orgChart,
        headers: headers,
      );
      debugPrint('ORG CHART STATUS: ${response.statusCode}');
      debugPrint('ORG CHART BODY: ${response.data}');

      if (request != _request) return;

      final body = response.data;
      if (response.statusCode != 200 ||
          body is! Map ||
          body['success'] != true ||
          body['data'] is! List) {
        throw Exception(
          body is Map
              ? (body['message']?.toString() ?? 'Unable to load org chart')
              : 'Unable to load org chart',
        );
      }

      final firstLoad = roots.isEmpty;
      roots = (body['data'] as List)
          .whereType<Map>()
          .map((e) => OrgNode.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      // pehli baar upar ke 2 level khule
      if (firstLoad) {
        for (final root in roots) {
          if (root.children.isNotEmpty) _expanded.add(root.id);
          for (final child in root.children) {
            if (child.children.isNotEmpty) _expanded.add(child.id);
          }
        }
      }
    } catch (e) {
      if (request != _request) return;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('ORG CHART ERROR: $e');
    }

    if (request != _request) return;
    isLoading = false;
    notifyListeners();
  }
}
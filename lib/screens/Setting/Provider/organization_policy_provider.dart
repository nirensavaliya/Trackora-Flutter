import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../../core/constants/api_service.dart';
import '../../../core/storage/local_storage.dart';

enum OrgSection {
  organisation('Organisation', ApiConstants.organizationDetails),
  post('Post', ApiConstants.postDetails),
  policies('Policies', ApiConstants.schemeDetails),
  shiftPattern('Shift Pattern', ApiConstants.shiftPatternDetails);

  const OrgSection(this.label, this.path);
  final String label;
  final String path;
}

class LoadState {
  dynamic data;
  bool loading = false;
  String? error;
}

class OrganizationPolicyProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  final _details = {for (final s in OrgSection.values) s: LoadState()};
  final _history = {for (final s in OrgSection.values) s: LoadState()};

  bool _disposed = false;

  OrgSection selected = OrgSection.organisation;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();

    if (token == null || token.isEmpty) return null;

    return {'Authorization': 'Bearer $token', 'accept': 'application/json'};
  }

  LoadState details(OrgSection s) => _details[s]!;
  LoadState history(OrgSection s) => _history[s]!;

  void select(OrgSection s) {
    selected = s;
    notifyListeners();

    if (details(s).data == null) fetchDetails(s);
  }

  Future<void> fetchDetails(OrgSection s) => _load(details(s), s.path);

  Future<void> fetchHistory(OrgSection s) =>
      _load(history(s), '${s.path}/history');

  Future<void> _load(LoadState state, String path) async {
    if (state.loading) return;

    state.loading = true;
    state.error = null;

    // Deferred so it is safe to call from initState.
    await Future.microtask(() {});

    notifyListeners();

    try {
      final headers = _headers;

      if (headers == null) {
        throw Exception('Please login again');
      }

      final res = await _api.getRequest(path, headers: headers);

      final body = res.data;

      if (res.statusCode != 200 || body is! Map || body['success'] == false) {
        throw Exception(body is Map ? body['message'] : 'Request failed');
      }

      state.data = body['data'];
    } catch (e) {
      state.error = e.toString().replaceFirst('Exception: ', '');
    }

    state.loading = false;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/role_permission_model.dart';

class RoleProvider extends ChangeNotifier {
  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  List<PermissionModel> permissions = [];
  List<RoleModel> roles = [];
  List<OptionModel> branches = [], departments = [];
  final Map<String, Set<String>> _drafts = {}; // roleId -> unsaved ticks
  String? selectedId;
  bool isLoading = false, isSaving = false;
  String? error;

  bool get hasChanges => _drafts.isNotEmpty;
  bool isChanged(String id) => _drafts.containsKey(id);

  RoleModel? get selected {
    for (final r in roles) {
      if (r.id == selectedId) return r;
    }
    return roles.isEmpty ? null : roles.first;
  }

  Set<String> ticks(RoleModel r) => _drafts[r.id] ?? r.permissions;

  void select(String id) {
    selectedId = id;
    notifyListeners();
  }

  void toggle(RoleModel r, String key, bool value) {
    if (r.locked || isSaving) return;
    final next = {...ticks(r)};
    value ? next.add(key) : next.remove(key);
    // wapas original jaisa ho gaya to Save disable
    final same =
        next.length == r.permissions.length && next.containsAll(r.permissions);
    same ? _drafts.remove(r.id) : _drafts[r.id] = next;
    notifyListeners();
  }

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final meta = await _get('${ApiConstants.roles}/permissions');
      permissions = (meta['permissions'] as List)
          .map((e) => PermissionModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      roles = ((await _get(ApiConstants.roles)) as List)
          .map((e) => RoleModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      error = _message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  /// Dialog ke Branches / Departments
  Future<void> loadOptions() async {
    Future<List<OptionModel>> fetch(String url) async {
      try {
        final data = await _get(url);
        final list = data is Map ? data['items'] as List : data as List;
        return list
            .map((e) => OptionModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (e) {
        debugPrint('OPTION ERROR = $e');
        return [];
      }
    }

    branches = await fetch(ApiConstants.branches);
    departments = await fetch(ApiConstants.departments);
    notifyListeners();
  }

  /// Saare badle hue roles PATCH karta hai
  Future<String?> saveChanges() => _submit(() async {
    for (final entry in _drafts.entries.toList()) {
      _data(
        await ApiService().patchRequest(
          '${ApiConstants.roles}/${entry.key}',
          data: {'permissions': entry.value.toList()},
          headers: _headers,
        ),
      );
      _drafts.remove(entry.key);
    }
  });

  Future<String?> createRole(Map<String, dynamic> body) => _submit(() async {
    final data = _data(
      await ApiService().postRequest(
        ApiConstants.roles,
        data: body,
        headers: _headers,
      ),
    );
    if (data is Map) selectedId = data['id']?.toString();
  });

  Future<String?> _submit(Future<void> Function() action) async {
    if (isSaving) return 'Please wait';
    isSaving = true;
    notifyListeners();
    try {
      await action();
      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<dynamic> _get(String url) async =>
      _data(await ApiService().getRequest(url, headers: _headers));

  dynamic _data(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      throw Exception(_serverMessage(body) ?? 'Something went wrong');
    }
    return body is Map ? body['data'] : null;
  }

  String? _serverMessage(dynamic body) {
    if (body is! Map) return null;
    final error = body['error'];
    return (body['message'] ?? (error is Map ? error['message'] : error))
        ?.toString();
  }

  String _message(Object e) {
    debugPrint('ROLE ERROR = $e');
    if (e is DioException) {
      return _serverMessage(e.response?.data) ?? 'Something went wrong';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }
}

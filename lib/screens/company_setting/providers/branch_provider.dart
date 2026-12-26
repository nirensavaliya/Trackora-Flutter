import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/branch_model.dart';
import 'package:trackora/data/models/company_settings_model.dart';

class BranchProvider extends ChangeNotifier {
  Map<String, String> get _headers => {
    'Authorization':
        'Bearer ${GetStorageData.readString(GetStorageData.token) ?? ''}',
  };

  static const int pageSize = 20;
  static const LatLng fallbackOffice = LatLng(21.1702, 72.8311);

  List<Branch> _items = [];
  List<BranchState> states = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  String? error;
  String? loadMoreError;
  int page = 1;
  int total = 0;
  int _loadId = 0;

  List<Branch> get items => _items;
  bool get hasMore => _items.length < total;

  String stateName(String? code) {
    if (code == null || code.isEmpty) return '—';
    for (final state in states) {
      if (state.code == code) return state.name;
    }
    return code;
  }

  Future<void> load() async {
    final id = ++_loadId;
    isLoading = true;
    isLoadingMore = false;
    error = null;
    loadMoreError = null;
    notifyListeners();

    try {
      if (states.isEmpty) await _loadStates();
      final result = await _fetch(1);
      if (id != _loadId) return;
      _items = result.items;
      page = 1;
      total = result.total;
    } catch (e) {
      if (id != _loadId) return;
      error = _message(e);
    }

    if (id != _loadId) return;
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoading || isLoadingMore || !hasMore) return;
    final id = _loadId;
    isLoadingMore = true;
    loadMoreError = null;
    notifyListeners();

    try {
      final result = await _fetch(page + 1);
      if (id != _loadId) return;

      final ids = _items.map((e) => e.id).toSet();
      _items = [..._items, ...result.items.where((e) => !ids.contains(e.id))];
      page++;
      total = result.items.isEmpty ? _items.length : result.total;
    } catch (e) {
      if (id != _loadId) return;
      loadMoreError = _message(e);
    }

    isLoadingMore = false;
    notifyListeners();
  }

  Future<({List<Branch> items, int total})> _fetch(int requested) async {
    final data = _data(
      await ApiService().getRequest(
        '${ApiConstants.branches}?page=$requested&pageSize=$pageSize',
        headers: _headers,
      ),
    );
    final list = (data['items'] as List? ?? [])
        .map((e) => Branch.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return (
      items: list,
      total: (data['total'] as num?)?.toInt() ?? list.length,
    );
  }

  Future<void> _loadStates() async {
    final response = await ApiService().getRequest(
      ApiConstants.branchStates,
      headers: _headers,
    );
    final body = response.data;
    final code = response.statusCode ?? 0;
    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }
    final data = body is Map ? body['data'] : null;
    states = (data is List ? data : const [])
        .map((e) => BranchState.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((s) => s.code.isNotEmpty)
        .toList();
  }

  final nameController = TextEditingController();
  final codeController = TextEditingController();
  final addressController = TextEditingController();
  final cityController = TextEditingController();
  final radiusController = TextEditingController();
  String? stateCode;
  String? ptStateCode;
  double? lat;
  double? lng;
  bool isSaving = false;
  bool locating = false;
  Branch? editing;
  int mapFocus = 0;

  bool get hasPin => lat != null && lng != null;

  LatLng get mapTarget => hasPin ? LatLng(lat!, lng!) : fallbackOffice;

  double? get radiusMeters {
    final value = double.tryParse(radiusController.text.trim());
    if (value == null || value <= 0) return null;
    return value;
  }

  void initForm([Branch? branch]) {
    editing = branch;
    nameController.text = branch?.name ?? '';
    codeController.text = branch?.code ?? '';
    addressController.text = branch?.address ?? '';
    cityController.text = branch?.city ?? '';
    radiusController.text = branch?.geoFenceRadiusMeters?.toString() ?? '';
    stateCode = branch?.state;
    ptStateCode = branch?.ptState;
    lat = branch?.lat;
    lng = branch?.lng;
    locating = false;
    mapFocus++;
  }

  void setStateCode(String? value) {
    stateCode = value;
    notifyListeners();
  }

  void setPtStateCode(String? value) {
    ptStateCode = value;
    notifyListeners();
  }

  void setPin(LatLng point) {
    lat = point.latitude;
    lng = point.longitude;
    mapFocus++;
    notifyListeners();
  }

  void clearPinAndFence() {
    lat = null;
    lng = null;
    radiusController.clear();
    mapFocus++;
    notifyListeners();
  }

  void radiusChanged(String _) => notifyListeners();

  Future<String?> useMyGps() async {
    if (locating) return null;
    locating = true;
    notifyListeners();
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) return 'Turn on location to use GPS';

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return 'Location permission is required';
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      setPin(LatLng(position.latitude, position.longitude));
      return null;
    } catch (_) {
      return 'Could not read current location';
    } finally {
      locating = false;
      notifyListeners();
    }
  }

  Future<String?> save() async {
    if (isSaving) return 'Already saving';
    final name = nameController.text.trim();
    final code = codeController.text.trim();
    if (name.isEmpty) return 'Name is required';
    if (code.isEmpty) return 'Code is required';

    isSaving = true;
    notifyListeners();

    try {
      final body = <String, dynamic>{
        'name': name,
        'code': code,
        'address': _emptyToNull(addressController.text),
        'city': _emptyToNull(cityController.text),
        'state': stateCode,
        'ptState': ptStateCode,
        'lat': lat,
        'lng': lng,
        'geoFenceRadiusMeters': radiusMeters?.round(),
      };

      final response = editing == null
          ? await ApiService().postRequest(
              ApiConstants.branches,
              data: body,
              headers: _headers,
            )
          : await ApiService().patchRequest(
              '${ApiConstants.branches}/${editing!.id}',
              data: body,
              headers: _headers,
            );
      _data(response);
      await load();
      return null;
    } catch (e) {
      return _message(e);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> delete(Branch branch) async {
    if (branch.isDefault) return 'Head office cannot be deleted';
    try {
      _check(
        await ApiService().deleteRequest(
          '${ApiConstants.branches}/${branch.id}',
          headers: _headers,
        ),
      );
      await load();
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  String? _emptyToNull(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  Map<String, dynamic> _data(dynamic response) {
    final body = _check(response);
    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Map<String, dynamic> _check(dynamic response) {
    final int code = response.statusCode ?? 0;
    final body = response.data;
    if (code < 200 ||
        code >= 300 ||
        (body is Map && body['success'] == false)) {
      throw _ApiException(_serverMessage(body) ?? 'Something went wrong');
    }
    return body is Map ? Map<String, dynamic>.from(body) : {};
  }

  String? _serverMessage(dynamic body) {
    if (body is! Map) return null;
    final error = body['error'];
    final message =
        body['message'] ?? (error is Map ? error['message'] : error);
    return message?.toString();
  }

  String _message(Object e) {
    if (e is _ApiException) return e.message;
    debugPrint('BRANCH ERROR = $e');
    if (e is DioException) {
      final message = _serverMessage(e.response?.data);
      if (message != null) return message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    nameController.dispose();
    codeController.dispose();
    addressController.dispose();
    cityController.dispose();
    radiusController.dispose();
    super.dispose();
  }
}

class _ApiException implements Exception {
  _ApiException(this.message);
  final String message;
}

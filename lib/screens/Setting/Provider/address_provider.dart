import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/address_model.dart';

class AddressProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isSaving = false;
  bool saved = false;
  String? errorMessage;

  AddressBlock present = AddressBlock();
  AddressBlock permanent = AddressBlock();
  List<LocationOption> countries = [];
  List<LocationOption> presentStates = [];
  List<LocationOption> presentCities = [];
  List<LocationOption> permanentStates = [];
  List<LocationOption> permanentCities = [];

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  String? _message(dynamic body, String fallback) {
    if (body is Map) {
      final message = body['message']?.toString().trim() ?? '';
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }

  bool _ok(dynamic body) {
    if (body is! Map) return false;
    if (body['success'] == false) return false;
    return body['data'] != null;
  }

  Future<void> load() async {
    final headers = _headers;
    if (headers == null) {
      errorMessage = 'Please login again';
      notifyListeners();
      return;
    }

    isLoading = true;
    errorMessage = null;
    saved = false;
    notifyListeners();

    await _loadCountries(headers);
    await _loadAddress(headers);
    await _loadStates(headers, present: true);
    await _loadCities(headers, present: true);
    await _loadStates(headers, present: false);
    await _loadCities(headers, present: false);

    isLoading = false;
    notifyListeners();
  }

  void markEdited() {
    if (!saved) return;
    saved = false;
    notifyListeners();
  }

  Future<void> changeCountry(String countryId, {required bool present}) async {
    final block = present ? this.present : permanent;
    block.countryId = countryId;
    block.stateId = '';
    block.cityId = '';
    if (present) {
      presentStates = [];
      presentCities = [];
    } else {
      permanentStates = [];
      permanentCities = [];
    }
    saved = false;
    notifyListeners();

    final headers = _headers;
    if (headers == null || countryId.isEmpty) return;
    isLoading = true;
    notifyListeners();
    await _loadStates(headers, present: present);
    isLoading = false;
    notifyListeners();
  }

  Future<void> changeState(String stateId, {required bool present}) async {
    final block = present ? this.present : permanent;
    block.stateId = stateId;
    block.cityId = '';
    if (present) {
      presentCities = [];
    } else {
      permanentCities = [];
    }
    saved = false;
    notifyListeners();

    final headers = _headers;
    if (headers == null || stateId.isEmpty) return;
    isLoading = true;
    notifyListeners();
    await _loadCities(headers, present: present);
    isLoading = false;
    notifyListeners();
  }

  void changeCity(String cityId, {required bool present}) {
    final block = present ? this.present : permanent;
    block.cityId = cityId;
    saved = false;
    notifyListeners();
  }

  Future<String?> save() async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSaving) return 'Address is already saving';

    isSaving = true;
    saved = false;
    notifyListeners();
    try {
      final payload = {
        'present': present.toJson(),
        'permanent': permanent.toJson(),
      };
      final response = await ApiService().patchRequest(
        ApiConstants.myAddress,
        data: payload,
        headers: headers,
      );
      debugPrint('ADDRESS SAVE STATUS: ${response.statusCode}');
      debugPrint('ADDRESS SAVE BODY: ${response.data}');
      final code = response.statusCode ?? 0;
      if (code != 200 && code != 201) {
        return _message(response.data, 'Unable to update address');
      }
      if (response.data is Map && response.data['success'] == false) {
        return _message(response.data, 'Unable to update address');
      }
      saved = true;
      return null;
    } catch (e) {
      debugPrint('ADDRESS SAVE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<void> _loadAddress(Map<String, String> headers) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.myAddress,
        headers: headers,
      );
      debugPrint('ADDRESS GET STATUS: ${response.statusCode}');
      debugPrint('ADDRESS GET BODY: ${response.data}');
      if (response.statusCode != 200 || response.data is! Map) return;
      final data = response.data['data'];
      if (data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      present = AddressBlock.fromJson(
        map['present'] is Map
            ? Map<String, dynamic>.from(map['present'] as Map)
            : map,
      );
      permanent = AddressBlock.fromJson(
        map['permanent'] is Map
            ? Map<String, dynamic>.from(map['permanent'] as Map)
            : null,
      );
    } catch (e) {
      debugPrint('ADDRESS GET ERROR: $e');
    }
  }

  Future<void> _loadCountries(Map<String, String> headers) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.locationCountries,
        headers: headers,
      );
      debugPrint('ADDRESS COUNTRY STATUS: ${response.statusCode}');
      debugPrint('ADDRESS COUNTRY BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(_message(response.data, 'Unable to load countries'));
      }
      countries = _options(response.data['data'], 'country_name');
    } catch (e) {
      countries = [];
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('ADDRESS COUNTRY ERROR: $e');
    }
  }

  Future<void> _loadStates(
    Map<String, String> headers, {
    required bool present,
  }) async {
    final countryId = present ? this.present.countryId : permanent.countryId;
    if (countryId.isEmpty) return;
    try {
      final response = await ApiService().getRequest(
        ApiConstants.locationStates(countryId),
        headers: headers,
      );
      debugPrint('ADDRESS STATE STATUS: ${response.statusCode}');
      debugPrint('ADDRESS STATE BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(_message(response.data, 'Unable to load states'));
      }
      final states = _options(response.data['data'], 'state_name');
      if (present) {
        presentStates = states;
      } else {
        permanentStates = states;
      }
    } catch (e) {
      if (present) {
        presentStates = [];
      } else {
        permanentStates = [];
      }
      debugPrint('ADDRESS STATE ERROR: $e');
    }
  }

  Future<void> _loadCities(
    Map<String, String> headers, {
    required bool present,
  }) async {
    final stateId = present ? this.present.stateId : permanent.stateId;
    if (stateId.isEmpty) return;
    try {
      final response = await ApiService().getRequest(
        ApiConstants.locationCities(stateId),
        headers: headers,
      );
      debugPrint('ADDRESS CITY STATUS: ${response.statusCode}');
      debugPrint('ADDRESS CITY BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(_message(response.data, 'Unable to load cities'));
      }
      final cities = _options(response.data['data'], 'city_name');
      if (present) {
        presentCities = cities;
      } else {
        permanentCities = cities;
      }
    } catch (e) {
      if (present) {
        presentCities = [];
      } else {
        permanentCities = [];
      }
      debugPrint('ADDRESS CITY ERROR: $e');
    }
  }

  List<LocationOption> _options(dynamic data, String nameKey) {
    if (data is! List) return [];
    return [
      for (final item in data)
        if (item is Map && (item['id']?.toString() ?? '').isNotEmpty)
          LocationOption(
            id: item['id'].toString(),
            name: item[nameKey]?.toString() ?? item['id'].toString(),
          ),
    ];
  }
}

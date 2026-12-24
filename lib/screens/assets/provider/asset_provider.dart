import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/asset_model.dart';
import 'package:trackora/data/models/employee_model.dart';

import '../../../data/models/asset_assign_request.dart';
import '../../../data/models/asset_return_request.dart'; // adjust path

class AssetProvider extends ChangeNotifier {
  List<AssetModel> assets = [];

  bool isLoading = false;
  String? errorMessage;

  List<Employee> employees = [];
  bool isEmployeesLoading = false;
  String? employeesError;

  bool _disposed = false;

  String get _token =>
      GetStorageData.readString(GetStorageData.token)?.toString() ?? '';

  Map<String, String> get _authHeader {
    final token = _token;
    return token.isEmpty ? {} : {'Authorization': 'Bearer $token'};
  }

  // GET /assets
  Future<void> fetchAssets() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.assets,
        headers: _authHeader,
      );

      final body = response.data;

      if (body['success'] == true) {
        final data = body['data'];

        // Supports both normal and paginated responses.
        final List<dynamic> items = data is List
            ? data
            : (data is Map ? data['items'] ?? [] : []);

        assets = items
            .map((e) => AssetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        errorMessage = body['message']?.toString() ?? 'Unable to fetch assets.';
      }
    } on DioException catch (e) {
      final body = e.response?.data;
      errorMessage =
          (body is Map ? body['message']?.toString() : null) ??
          'Unable to fetch assets.';
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // GET /employees
  Future<void> fetchEmployees() async {
    if (isEmployeesLoading) return;

    isEmployeesLoading = true;
    employeesError = null;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.employees,
        headers: _authHeader,
      );

      final result = EmployeeResponse.fromJson(
        Map<String, dynamic>.from(response.data),
      );

      if (result.success == true) {
        employees = result.data ?? [];
      } else {
        employeesError = 'Unable to fetch employees.';
      }
    } catch (e) {
      employeesError = 'Unable to fetch employees.';
      debugPrint('Fetch Employees Error: $e');
    } finally {
      isEmployeesLoading = false;
      notifyListeners();
    }
  }

  // POST /assets
  Future<String?> createAsset(AssetModel asset) {
    return _save(
      () => ApiService().postRequest(
        ApiConstants.assets,
        data: _assetBody(asset),
        headers: _authHeader,
      ),
      'Unable to add asset.',
    );
  }

  // PATCH /assets/{id}
  Future<String?> updateAsset(AssetModel asset) {
    return _save(
      () => ApiService().patchRequest(
        ApiConstants.assetById(asset.id),
        data: {
          ..._assetBody(asset),
          // ISSUED is set by the issue action, so it isn't sent back.
          if (asset.status != 'ISSUED') 'status': asset.status,
        },
        headers: _authHeader,
      ),
      'Unable to update asset.',
    );
  }

  // POST /assets/{id}/assign
  Future<String?> issueAsset(String assetId, AssetAssignRequest request) {
    return _save(
      () => ApiService().postRequest(
        ApiConstants.assetAssign(assetId),
        data: request.toJson(),
        headers: _authHeader,
      ),
      'Unable to issue asset.',
    );
  }

  // POST /assets/{id}/return
  Future<String?> returnAsset(String assetId, AssetReturnRequest request) {
    return _save(
          () => ApiService().postRequest(
        ApiConstants.assetReturn(assetId),
        data: request.toJson(),
        headers: _authHeader,
      ),
      'Unable to take back asset.',
    );
  }

  Map<String, dynamic> _assetBody(AssetModel asset) => {
    'tag': asset.tag,
    'type': asset.type,
    'name': asset.name,
    'serial': asset.serial,
    'cost': asset.cost,
    if (asset.purchaseDate != null)
      'purchaseDate': DateFormat('yyyy-MM-dd').format(asset.purchaseDate!),
  };

  // Returns null on success, otherwise the error message.
  Future<String?> _save(
    Future<dynamic> Function() request,
    String fallback,
  ) async {
    try {
      final response = await request();
      final body = response.data;

      if (body is Map && body['success'] == true) {
        fetchAssets(); // refresh the list without blocking the dialog
        return null;
      }

      return (body is Map ? body['message']?.toString() : null) ?? fallback;
    } on DioException catch (e) {
      final body = e.response?.data;
      return (body is Map ? body['message']?.toString() : null) ?? fallback;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  // The screen can close before the request finishes.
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

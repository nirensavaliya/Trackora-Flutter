import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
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

  bool isExporting = false;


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

  // GET /assets?format=xlsx
  // Returns a message to show, or null if the user cancels the save dialog.
  Future<String?> exportAssets() async {
    if (isExporting) return null;

    isExporting = true;
    notifyListeners();

    try {
      final response = await Dio().get<List<int>>(
        '${ApiConstants.baseurl}${ApiConstants.assets}',
        queryParameters: {'format': 'xlsx'},
        options: Options(
          headers: _authHeader,
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 60),
        ),
      );

      final bytes = response.data ?? <int>[];

      // An .xlsx file is a zip, so it starts with "PK".
      if (bytes.length < 2 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
        return 'The server did not return an Excel file.';
      }

      final date = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
      final fileName = 'assets_$date.xlsx';

      if (Platform.isAndroid) {
        await const MethodChannel('trackora/downloads').invokeMethod('save', {
          'name': fileName,
          'bytes': Uint8List.fromList(bytes),
        });
        return 'Saved to Downloads: $fileName';
      }

      final dir = await getApplicationDocumentsDirectory();
      await File('${dir.path}/$fileName').writeAsBytes(bytes, flush: true);
      return 'Saved to Files: $fileName';
    } on DioException catch (e) {
      return _bytesErrorMessage(e.response?.data) ?? 'Unable to export assets.';
    } catch (e) {
      debugPrint('Export Assets Error: $e');
      return 'Unable to export assets.';
    } finally {
      isExporting = false;
      notifyListeners();
    }
  }

  // Error responses also arrive as bytes, so decode them to read the message.
  String? _bytesErrorMessage(dynamic data) {
    if (data is! List<int>) return null;
    try {
      final body = jsonDecode(utf8.decode(data));
      return body is Map ? body['message']?.toString() : null;
    } catch (_) {
      return null;
    }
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

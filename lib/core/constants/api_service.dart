import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../app/app.dart';
import '../../app/routes.dart';
import '../storage/local_storage.dart';


class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() => _instance;

  late Dio _dio;
  static bool _isLoggingOut = false;
  static bool _logoutNavigationScheduled = false;
  static const String _retriedKey = 'retriedAfterRefresh';
  Future<bool>? _refreshing;
  ApiService._internal() {
    _createDio();
  }

  void _createDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseurl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          "accept": "application/json",
          "Content-Type": "application/json",
        },
      ),
    );

    _dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestBody: true,
        responseBody: true,
        error: true,
      ),
    );

    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onResponse: (response, handler) async {
          if (response.statusCode != 401) {
            handler.next(response);
            return;
          }
          final retried = await _retryAfterRefresh(response.requestOptions);
          if (retried != null) {
            handler.resolve(retried);
            return;
          }
          if (!_isAuthPath(response.requestOptions.path)) {
            await _forceLogout();
          }
          handler.next(response);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode != 401) {
            handler.next(error);
            return;
          }
          debugPrint('401 Unauthorized: ${error.requestOptions.path}');
          final retried = await _retryAfterRefresh(error.requestOptions);
          if (retried != null) {
            handler.resolve(retried);
            return;
          }
          if (!_isAuthPath(error.requestOptions.path)) {
            await _forceLogout();
          }
          handler.next(error);
        },

        // onError: (error, handler) async {
        //   final path = error.requestOptions.path;
        //
        //   if (error.response?.statusCode == 401) {
        //     if (path.contains(ApiConstants.login) ||
        //         path.contains(ApiConstants.earning) ||
        //         path.contains(ApiConstants.registerTenant) ||
        //         path.contains(ApiConstants.employees) ||
        //         path.contains(ApiConstants.tasks) ||
        //         path.contains(ApiConstants.attendance)) {
        //       return handler.next(error);
        //     }
        //     print("⚠️ Token expired → Auto logout");
        //
        //     await GetStorageData.removeData(GetStorageData.token);
        //     await GetStorageData.removeData(GetStorageData.userType);
        //     await GetStorageData.removeData(GetStorageData.isOtpVerified);
        //
        //     navigatorKey.currentState?.pushNamedAndRemoveUntil(
        //       AppRoutes.loginScreen,
        //           (route) => false,
        //     );          }
        //
        //   return handler.next(error);
        // },
      ),
    );
  }

  bool _isAuthPath(String path) {
    return path.contains(ApiConstants.login) ||
        path.contains(ApiConstants.generateAccessToken) ||
        path.contains(ApiConstants.registerTenant);
  }

  String? _firstString(Map data, List<String> keys) {
    for (final key in keys) {
      final value = data[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  Future<bool> _refreshAccessToken() {
    return _refreshing ??= _doRefresh().whenComplete(() {
      _refreshing = null;
    });
  }

  Future<bool> _doRefresh() async {
    final refreshToken =
        GetStorageData.readString(GetStorageData.refreshToken)?.toString() ?? '';
    if (refreshToken.isEmpty) {
      debugPrint('REFRESH SKIPPED: refresh token missing');
      return false;
    }

    try {
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseurl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $refreshToken',
          },
        ),
      );
      final response = await refreshDio.post(
        ApiConstants.generateAccessToken,
        options: Options(validateStatus: (status) => true),
      );
      final body = response.data;
      debugPrint('REFRESH STATUS: ${response.statusCode}');
      if (body is Map) {
        debugPrint('REFRESH BODY KEYS: ${body.keys.toList()}');
        final data = body['data'];
        if (data is Map) {
          debugPrint('REFRESH DATA KEYS: ${data.keys.toList()}');
        }
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        return false;
      }
      if (body is! Map || body['success'] == false) return false;

      final source = body['data'] is Map
          ? Map<String, dynamic>.from(body['data'] as Map)
          : Map<String, dynamic>.from(body);
      final accessToken = _firstString(source, [
        'access_token',
        'accessToken',
        'token',
      ]);
      final nextRefresh = _firstString(source, [
        'refresh_token',
        'refreshToken',
        'refresh',
      ]);
      if (accessToken == null) {
        debugPrint('REFRESH FAILED: access token missing');
        return false;
      }

      await GetStorageData.saveString(GetStorageData.token, accessToken);
      if (nextRefresh != null) {
        await GetStorageData.saveString(GetStorageData.refreshToken, nextRefresh);
      }
      debugPrint('REFRESH SAVED');
      return true;
    } catch (e) {
      debugPrint('REFRESH ERROR: $e');
      return false;
    }
  }

  Future<Response?> _retryAfterRefresh(RequestOptions options) async {
    if (_isAuthPath(options.path)) return null;
    if (options.extra[_retriedKey] == true) return null;

    final sentAuth = options.headers['Authorization']?.toString() ?? '';
    final currentToken =
        GetStorageData.readString(GetStorageData.token)?.toString() ?? '';
    final alreadyFresh = currentToken.isNotEmpty &&
        sentAuth.isNotEmpty &&
        sentAuth != 'Bearer $currentToken';

    if (!alreadyFresh) {
      final refreshed = await _refreshAccessToken();
      if (!refreshed) return null;
    }

    final token =
        GetStorageData.readString(GetStorageData.token)?.toString() ?? '';
    if (token.isEmpty) return null;

    options.extra[_retriedKey] = true;
    options.headers['Authorization'] = 'Bearer $token';
    debugPrint('RETRY AFTER REFRESH: ${options.path}');
    try {
      return await _dio.fetch(options);
    } on DioException catch (e) {
      return e.response;
    }
  }

  Future<void> _forceLogout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    try {
      await GetStorageData.removeData(GetStorageData.token);
      await GetStorageData.removeData(GetStorageData.refreshToken);
      await GetStorageData.removeData(GetStorageData.loginData);
      await GetStorageData.removeData(GetStorageData.userType);
      await GetStorageData.removeData(GetStorageData.userId);
      await GetStorageData.removeData(GetStorageData.companyCode);
      await GetStorageData.removeData(GetStorageData.isOtpVerified);

      if (!_logoutNavigationScheduled) {
        _logoutNavigationScheduled = true;
        final navigator = navigatorKey.currentState;
        if (navigator != null) {
          navigator.pushNamedAndRemoveUntil(
            AppRoutes.loginScreen,
            (route) => false,
          );
        } else {
          debugPrint('Navigator is null; navigation not performed.');
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Logout failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isLoggingOut = false;
      _logoutNavigationScheduled = false;
    }
  }

  void updateBaseUrl(String url) {
    _dio.options.baseUrl = url;
  }

  void syncBaseUrlFromEnvironment() {
    // updateBaseUrl(ApiEnvironment.baseUrl);
  }

  /// Reusable GET Method
  Future<Response> getRequest(
      String endpoint, {
        Map<String, dynamic>? queryParams,
        Map<String, dynamic>? headers,
        ResponseType? responseType,
        Duration? receiveTimeout,
        bool Function(int?)? validateStatus,
      }) async {
    try {
      final response = await _dio.get(
        endpoint,
        queryParameters: queryParams,
        options: Options(
          headers: headers,
          responseType: responseType,
          receiveTimeout: receiveTimeout,
          validateStatus: validateStatus,
        ),
      );
      return response;
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? data["message"] : null;
      throw Exception(message ?? "API Error");
    }
  }

  /// Generic POST
  Future<Response> postRequest(
      String endpoint, {
        dynamic data,
        Map<String, dynamic>? queryParams,
        Map<String, dynamic>? headers,
        ResponseType? responseType,
        Duration? receiveTimeout,
      }) async {
    try {
      final response = await _dio.post(
        endpoint,
        data: data,
        queryParameters: queryParams,
        options: Options(
          headers: headers,
          validateStatus: (status) => true,
          responseType: responseType,
          receiveTimeout: receiveTimeout,
        ),
      );
      print('POST--API---${response}');
      return response;
    } on DioException catch (e) {
      throw Exception(e.response?.data?["message"] ?? "POST API Error");
    }
  }

  Future<Response> putRequest(
      String url, {
        dynamic data,
        Map<String, String>? headers,
      }) async {
    return await _dio.put(
      url,
      data: data,
      options: Options(headers: headers),
    );
  }

  Future<Response> deleteRequest(
      String url, {
        Map<String, dynamic>? data,
        Map<String, String>? headers,
      }) async {
    print("---- DELETE API CALLED ----");
    print("Base URL: ${url}");
    print("Full URL: ${_dio.options.baseUrl}$url");
    print("Headers: $headers");
    print("Body: $data");
    return await _dio.delete(
      url,
      data: data,
      options: Options(headers: headers),
    );
  }

  /// Generic PATCH
  Future<Response> patchRequest(
      String url, {
        dynamic data,
        Map<String, dynamic>? headers,
      }) async {
    try {
      final response = await _dio.patch(
        url,
        data: data,
        options: Options(headers: headers, validateStatus: (status) => true),
      );
      print("PATCH API RESPONSE: $response");
      return response;
    } on DioException catch (e) {
      throw Exception(e.response?.data?["message"] ?? "PATCH API Error");
    }
  }
}

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import '../config/api_config.dart';

/// HTTP API Client
class ApiClient {
  late final Dio _dio;
  final SharedPreferences _prefs;

  ApiClient(this._prefs) {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {
        'Content-Type': 'application/json',
      },
    ));

    _setupInterceptors();
  }

  factory ApiClient.create(SharedPreferences prefs) {
    return ApiClient(prefs);
  }

  void _setupInterceptors() {
    // Request interceptor: Add auth token
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _prefs.getString(ApiConfig.accessTokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        // Handle 401 Unauthorized: Try refresh token
        if (error.response?.statusCode == 401) {
          final refreshToken = _prefs.getString(ApiConfig.refreshTokenKey);
          if (refreshToken != null) {
            try {
              await _refreshAccessToken();
              // Retry the failed request
              return handler.resolve(await _retry(error.requestOptions));
            } catch (e) {
              // Refresh failed, logout
              await _logout();
            }
          } else {
            await _logout();
          }
        }
        return handler.next(error);
      },
    ));

    // Log requests in debug mode
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        requestBody: true,
        responseBody: true,
      ));
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions requestOptions) async {
    final options = Options(
      method: requestOptions.method,
      headers: requestOptions.headers,
    );

    return _dio.request<dynamic>(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
    );
  }

  Future<void> _refreshAccessToken() async {
    try {
      final refreshToken = _prefs.getString(ApiConfig.refreshTokenKey);
      if (refreshToken == null) return;

      final response = await _dio.post(
        '/api/v1/auth/refresh',
        data: {'refresh_token': refreshToken},
      );

      final accessToken = response.data['tokens']['access_token'];
      final newRefreshToken = response.data['tokens']['refresh_token'];

      await _prefs.setString(ApiConfig.accessTokenKey, accessToken);
      await _prefs.setString(ApiConfig.refreshTokenKey, newRefreshToken);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _logout() async {
    await _prefs.remove(ApiConfig.accessTokenKey);
    await _prefs.remove(ApiConfig.refreshTokenKey);
    await _prefs.remove(ApiConfig.userIdKey);
    await _prefs.remove(ApiConfig.userKey);
  }

  /// GET request
  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) {
    return _dio.get(path, queryParameters: queryParameters);
  }

  /// POST request
  Future<Response> post(String path, {dynamic data}) {
    return _dio.post(path, data: data);
  }

  /// PUT request
  Future<Response> put(String path, {dynamic data}) {
    return _dio.put(path, data: data);
  }

  /// DELETE request
  Future<Response> delete(String path) {
    return _dio.delete(path);
  }
}

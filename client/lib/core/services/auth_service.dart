import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../services/error_handler.dart';
import '../storage/token_storage.dart';
import '../../features/auth/models/user_model.dart';
import 'api_client.dart';

/// Authentication Service
class AuthService {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final SharedPreferences _prefs;

  AuthService({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
    required SharedPreferences prefs,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage,
        _prefs = prefs;

  /// Login with username and password
  Future<UserModel> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _apiClient.post(
        '/api/v1/auth/login',
        data: {
          'username': username,
          'password': password,
        },
      );

      final data = response.data;

      // Check if login was successful
      if (data['success'] == false) {
        throw AppException(
          message: data['error'] ?? '登录失败',
          code: response.statusCode ?? 400,
        );
      }

      // Parse user data
      final user = UserModel.fromJson(data['user']);

      // Store tokens
      final tokens = data['tokens'];
      await _tokenStorage.saveAccessToken(tokens['access_token']);
      await _tokenStorage.saveRefreshToken(tokens['refresh_token']);
      await _tokenStorage.saveUserId(user.id);

      // Store user info
      await _prefs.setString(ApiConfig.userKey, jsonEncode(user.toJson()));

      return user;
    } on DioError catch (e) {
      throw ErrorHandler.handleDioError(e);
    }
  }

  /// Register new user
  Future<UserModel> register({
    required String username,
    required String password,
    required String phone,
    required String nickname,
  }) async {
    try {
      final response = await _apiClient.post(
        '/api/v1/auth/register',
        data: {
          'username': username,
          'password': password,
          'phone': phone,
          'nickname': nickname,
        },
      );

      final data = response.data;

      // Check if registration was successful
      if (data['success'] == false) {
        throw AppException(
          message: data['error'] ?? '注册失败',
          code: response.statusCode ?? 400,
        );
      }

      // Parse user data
      final user = UserModel.fromJson(data['user']);

      // Store tokens
      final tokens = data['tokens'];
      await _tokenStorage.saveAccessToken(tokens['access_token']);
      await _tokenStorage.saveRefreshToken(tokens['refresh_token']);
      await _tokenStorage.saveUserId(user.id);

      // Store user info
      await _prefs.setString(ApiConfig.userKey, jsonEncode(user.toJson()));

      return user;
    } on DioError catch (e) {
      throw ErrorHandler.handleDioError(e);
    }
  }

  /// Change password
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _apiClient.post(
        '/api/v1/auth/change-password',
        data: {
          'old_password': oldPassword,
          'new_password': newPassword,
        },
      );

      final data = response.data;

      // Check if change was successful
      if (data['success'] == false) {
        throw AppException(
          message: data['error'] ?? '修改密码失败',
          code: response.statusCode ?? 400,
        );
      }
    } on DioError catch (e) {
      throw ErrorHandler.handleDioError(e);
    }
  }

  /// Refresh access token
  Future<void> refreshToken(String refreshToken) async {
    try {
      final response = await _apiClient.post(
        '/api/v1/auth/refresh',
        data: {
          'refresh_token': refreshToken,
        },
      );

      final tokens = response.data['tokens'];
      await _tokenStorage.saveAccessToken(tokens['access_token']);
      await _tokenStorage.saveRefreshToken(tokens['refresh_token']);
    } on DioError catch (e) {
      throw ErrorHandler.handleDioError(e);
    }
  }

  /// Logout
  Future<void> logout() async {
    await _tokenStorage.clearTokens();
  }

  /// Get current user from storage
  Future<UserModel?> getCurrentUser() async {
    try {
      final userJson = _prefs.getString(ApiConfig.userKey);
      if (userJson == null) return null;
      return UserModel.fromJson(jsonDecode(userJson));
    } catch (e) {
      return null;
    }
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    return await _tokenStorage.isLoggedIn();
  }
}

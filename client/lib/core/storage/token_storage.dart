import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

/// Token Storage Service
class TokenStorage {
  final SharedPreferences _prefs;

  TokenStorage(this._prefs);

  factory TokenStorage.create(SharedPreferences prefs) {
    return TokenStorage(prefs);
  }

  /// Save access token
  Future<void> saveAccessToken(String token) async {
    await _prefs.setString(ApiConfig.accessTokenKey, token);
  }

  /// Get access token
  Future<String?> getAccessToken() async {
    return _prefs.getString(ApiConfig.accessTokenKey);
  }

  /// Save refresh token
  Future<void> saveRefreshToken(String token) async {
    await _prefs.setString(ApiConfig.refreshTokenKey, token);
  }

  /// Get refresh token
  Future<String?> getRefreshToken() async {
    return _prefs.getString(ApiConfig.refreshTokenKey);
  }

  /// Save user ID
  Future<void> saveUserId(String userId) async {
    await _prefs.setString(ApiConfig.userIdKey, userId);
  }

  /// Get user ID
  Future<String?> getUserId() async {
    return _prefs.getString(ApiConfig.userIdKey);
  }

  /// Clear all tokens
  Future<void> clearTokens() async {
    await _prefs.remove(ApiConfig.accessTokenKey);
    await _prefs.remove(ApiConfig.refreshTokenKey);
    await _prefs.remove(ApiConfig.userIdKey);
    await _prefs.remove(ApiConfig.userKey);
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null && token!.isNotEmpty;
  }
}

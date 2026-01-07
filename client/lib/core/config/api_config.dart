/// API Configuration
class ApiConfig {
  /// Base URL for HTTP API
  static const String baseUrl = 'http://192.168.123.178:3000';

  /// Base URL for WebSocket
  static const String wsUrl = 'ws://192.168.123.178:3001';

  /// Connection timeout
  static const Duration connectTimeout = Duration(seconds: 10);

  /// Receive timeout
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Token storage keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';
  static const String userKey = 'user_info';
}

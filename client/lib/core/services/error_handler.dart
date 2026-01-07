import 'package:dio/dio.dart';

/// App Exception
class AppException implements Exception {
  final String message;
  final int? code;

  const AppException({
    required this.message,
    this.code,
  });

  @override
  String toString() => message;
}

/// Error Handler
class ErrorHandler {
  /// Handle Dio errors
  static AppException handleDioError(DioError error) {
    if (error.type == DioErrorType.connectionTimeout ||
        error.type == DioErrorType.sendTimeout ||
        error.type == DioErrorType.receiveTimeout) {
      return const AppException(
        message: '网络连接超时，请检查网络设置',
        code: 408,
      );
    }

    if (error.type == DioErrorType.connectionError) {
      return const AppException(
        message: '无法连接到服务器，请检查网络',
        code: 0,
      );
    }

    if (error.response != null) {
      return _handleStatusCode(error.response!.statusCode!, error.response!.data);
    }

    return AppException(
      message: error.message ?? '未知错误',
      code: -1,
    );
  }

  /// Handle HTTP status codes
  static AppException _handleStatusCode(int statusCode, dynamic data) {
    // First try to extract error message from backend response
    if (data != null && data is Map) {
      final error = data['error'] as String?;
      final success = data['success'] as bool?;

      if (error != null && error.isNotEmpty) {
        return AppException(
          message: error,
          code: statusCode,
        );
      }

      // Handle backend's JSON error response format
      if (success == false && error != null) {
        return AppException(
          message: error,
          code: statusCode,
        );
      }
    }

    // Fallback to default status code handling
    switch (statusCode) {
      case 400:
        return const AppException(
          message: '请求参数错误',
          code: 400,
        );
      case 401:
        return const AppException(
          message: '登录已过期，请重新登录',
          code: 401,
        );
      case 403:
        return const AppException(
          message: '没有权限访问',
          code: 403,
        );
      case 404:
        return const AppException(
          message: '请求的资源不存在',
          code: 404,
        );
      case 500:
        return const AppException(
          message: '服务器错误，请稍后重试',
          code: 500,
        );
      default:
        return AppException(
          message: '请求失败: $statusCode',
          code: statusCode,
        );
    }
  }

  /// Handle general errors
  static AppException handleError(dynamic error) {
    if (error is DioError) {
      return handleDioError(error);
    }

    if (error is AppException) {
      return error;
    }

    return AppException(
      message: error.toString(),
      code: -1,
    );
  }

  /// Get user-friendly error message
  static String getErrorMessage(dynamic error) {
    final appException = ErrorHandler.handleError(error);
    return appException.message;
  }
}

import 'package:dio/dio.dart';

/// App Exception
class AppException implements Exception {
  final String message;
  final int? code;

  AppException({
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
    switch (statusCode) {
      case 400:
        return AppException(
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
        return AppException(
          message: '服务器错误，请稍后重试',
          code: 500,
        );
      default:
        if (data != null && data is Map) {
          final error = data['error'] as String?;
          return AppException(
            message: error,
            code: statusCode,
          );
        }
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

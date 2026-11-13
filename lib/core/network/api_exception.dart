import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? details;

  bool get isNetwork => code == 'NETWORK_ERROR' || code == 'TIMEOUT';
  bool get isUnauthorized => statusCode == 401;

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    final body = response?.data;

    if (body is Map && body['error'] is Map) {
      final payload = (body['error'] as Map).cast<String, dynamic>();
      return ApiException(
        code: payload['code']?.toString() ?? 'API_ERROR',
        message: payload['message']?.toString() ?? 'Request failed.',
        statusCode: response?.statusCode,
        details: payload['details'] is Map
            ? (payload['details'] as Map).cast<String, dynamic>()
            : null,
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          code: 'TIMEOUT',
          message: 'The request timed out. Please try again.',
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return const ApiException(
          code: 'NETWORK_ERROR',
          message: 'Could not reach the server. Check your connection.',
        );
      default:
        return ApiException(
          code: 'API_ERROR',
          message: 'Request failed. Please try again.',
          statusCode: response?.statusCode,
        );
    }
  }

  @override
  String toString() => 'ApiException($code): $message';
}

import 'package:dio/dio.dart';

import '../core/config.dart';

/// A failure the UI can show to the user as-is.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    final type = error.type;
    if (type == DioExceptionType.connectionTimeout ||
        type == DioExceptionType.sendTimeout ||
        type == DioExceptionType.receiveTimeout) {
      return const ApiException('The server took too long to respond.');
    }
    if (type == DioExceptionType.connectionError) {
      return const ApiException(
        'Could not reach the server. Check your connection and that the backend is running.',
      );
    }
    if (type == DioExceptionType.badResponse) {
      final status = error.response?.statusCode;
      return ApiException(
        _serverMessage(error.response?.data) ??
            'Server error (${status ?? 'unknown'}).',
        statusCode: status,
      );
    }
    return const ApiException('Something went wrong. Please try again.');
  }

  /// Our backend sends errors as { "error": { "message": "..." } }.
  static String? _serverMessage(Object? body) {
    if (body is Map && body['error'] is Map) {
      final message = (body['error'] as Map)['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    return null;
  }

  @override
  String toString() => message;
}

/// HTTP layer: knows the base URL and turns network errors into [ApiException].
class ApiClient {
  ApiClient({Dio? dio, String? baseUrl, String? deviceId})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
              // The free Render server sleeps when idle and needs up to about
              // a minute to wake up, so allow a long first response.
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 75),
              responseType: ResponseType.json,
              headers: {if (deviceId != null) 'X-Device-Id': deviceId},
            ),
          );

  final Dio _dio;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) {
    return _send(() => _dio.get<dynamic>(path, queryParameters: query));
  }

  Future<Map<String, dynamic>> post(String path, {Object? data}) {
    return _send(() => _dio.post<dynamic>(path, data: data));
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send(() => _dio.delete<dynamic>(path));
  }

  Future<Map<String, dynamic>> _send(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      final response = await request();
      final body = response.data;
      if (body is Map<String, dynamic>) return body;
      throw const ApiException('Unexpected response from the server.');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

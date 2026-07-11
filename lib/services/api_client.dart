import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  final Dio _dio;

  ApiClient({String? baseUrl, Dio? dio, Map<String, dynamic>? headers})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? '',
              connectTimeout: const Duration(minutes: 10),
              receiveTimeout: const Duration(minutes: 10),
              headers: headers,
              contentType: Headers.jsonContentType,
            ),
          );

  /// Performs a POST request to the specified [path].
  ///
  /// Returns a [Response] object. Throws [DioException] for API errors.
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) async {
    final mergedHeaders = <String, dynamic>{
      ..._dio.options.headers,
      ...?options?.headers,
    };
    _logRequest(path, data, mergedHeaders);

    try {
      final response = await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
      _logResponse(response);
      return response;
    } on DioException catch (e) {
      _logError(e);
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ApiClient] Unexpected error: $e');
      }
      throw Exception('Unexpected error: $e');
    }
  }

  void _logRequest(String path, dynamic data, Map<String, dynamic>? headers) {
    if (!kDebugMode) return;
    final maskedHeaders = _maskHeaders(headers);
    debugPrint('--> POST $path');
    debugPrint('Headers: $maskedHeaders');
    debugPrint('Body: $data');
    debugPrint('--> END POST');
  }

  void _logResponse(Response response) {
    if (!kDebugMode) return;
    final maskedHeaders = _maskHeaders(response.headers.map);
    debugPrint('<-- ${response.statusCode} ${response.requestOptions.path}');
    debugPrint('Headers: $maskedHeaders');
    debugPrint('Response: ${response.data}');
    debugPrint('<-- END HTTP');
  }

  void _logError(DioException error) {
    if (!kDebugMode) return;
    debugPrint(
      '<-- ERROR ${error.response?.statusCode} ${error.requestOptions.path}',
    );
    debugPrint('Message: ${error.message}');
    if (error.response?.data != null) {
      debugPrint('Error Response: ${error.response?.data}');
    }
    debugPrint('<-- END ERROR');
  }

  Map<String, dynamic> _maskHeaders(Map<String, dynamic>? headers) {
    if (headers == null) return {};
    final masked = Map<String, dynamic>.from(headers);
    final sensitiveKeys = [
      'x-goog-api-key',
      'authorization',
      'api-key',
      'key',
      'token',
    ];
    for (var key in masked.keys) {
      if (sensitiveKeys.any((s) => key.toLowerCase().contains(s))) {
        masked[key] = '***';
      }
    }
    return masked;
  }
}

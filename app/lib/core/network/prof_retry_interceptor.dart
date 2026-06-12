import 'dart:async';

import 'package:dio/dio.dart';

const String _kProfRetryCount = 'prof_retry_count';

/// Retries transient failures: timeouts, connection loss, and HTTP 5xx.
///
/// Expects [Dio.options.validateStatus] to reject 5xx so failures arrive as
/// [DioException] with a response (not as a successful [Response]).
///
/// Add this interceptor **after** other interceptors so it runs **first** on
/// error (Dio invokes `onError` in reverse registration order).
class ProfRetryInterceptor extends Interceptor {
  ProfRetryInterceptor({
    required this.dio,
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 300),
  });

  final Dio dio;

  /// Number of **retry attempts** after the initial call (e.g. 2 ⇒ 3 tries).
  final int maxRetries;

  final Duration baseDelay;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.type == DioExceptionType.cancel) {
      handler.next(err);
      return;
    }
    if (!_isRetriable(err)) {
      handler.next(err);
      return;
    }

    final opts = err.requestOptions;
    final attempt = opts.extra[_kProfRetryCount] as int? ?? 0;
    if (attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    opts.extra[_kProfRetryCount] = attempt + 1;
    final delay = baseDelay * (1 << attempt);
    await Future<void>.delayed(delay);

    try {
      final response = await dio.fetch(opts);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _isRetriable(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        final code = err.response?.statusCode ?? 0;
        return code >= 500;
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return false;
    }
  }
}

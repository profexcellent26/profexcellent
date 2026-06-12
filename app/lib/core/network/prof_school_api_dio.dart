import 'package:dio/dio.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/core/network/prof_api_envelope.dart';
import 'package:profexcellent/core/network/prof_auth_refresh_coordinator.dart';
import 'package:profexcellent/core/network/prof_retry_interceptor.dart';
import 'package:profexcellent/core/network/prof_token_refresh_interceptor.dart';
import 'package:profexcellent/core/tenant/school_tenant_context.dart';
import 'package:profexcellent/common/data/app_language.dart';
import 'package:profexcellent/locator.dart';

/// Builds the shared [Dio] instance for ProfExcellent school API calls
/// ([Constants.profApiBase]): auth headers, tenant id, locale, envelope
/// normalization, and consistent error handling.
Dio createProfSchoolApiDio() {
  final dio = Dio(
    BaseOptions(
      baseUrl: Constants.profApiBase,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: <String, dynamic>{
        'Accept': 'application/json',
        'x-api-key': Constants.apiKey,
      },
      // 401 → [onError] + [ProfTokenRefreshInterceptor]. Other 4xx: business errors.
      // 5xx: failure → [onError] + [ProfRetryInterceptor].
      validateStatus: (s) =>
          s != null && s < 500 && s != 401,
    ),
  );

  dio.interceptors.add(_ProfSchoolAuthInterceptor());
  dio.interceptors.add(_ProfApiEnvelopeInterceptor());
  dio.interceptors.add(_ProfApiErrorInterceptor());
  // Last registered = first invoked on error (LIFO).
  dio.interceptors.add(ProfRetryInterceptor(dio: dio));
  dio.interceptors.add(ProfTokenRefreshInterceptor(dio: dio));

  return dio;
}

class _ProfSchoolAuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skip_proactive_token_refresh'] != true) {
      try {
        await ProfAuthRefreshCoordinator.ensureProactiveRefreshIfNeeded();
      } catch (_) {
        // [AuthRepository.refreshToken] already cleared session on failure.
        handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.unknown,
            error: 'prof_token_refresh_failed',
          ),
        );
        return;
      }
    }
    final token = await AppData.getAccessToken();
    options.headers['Authorization'] = 'Bearer $token';
    if (options.data is! FormData) {
      options.headers['Content-Type'] = 'application/json';
    }
    try {
      options.headers['x-locale'] =
          locator<AppLanguage>().currentLanguage.toLowerCase();
    } catch (_) {}

    try {
      final id = locator<SchoolTenantContext>().schoolId;
      if (id != null && id.isNotEmpty) {
        options.headers['x-school-id'] = id;
      }
    } catch (_) {}

    handler.next(options);
  }
}

class _ProfApiEnvelopeInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    response.data =
        normalizeProfApiEnvelope(response.data, response.statusCode);
    handler.next(response);
  }
}

class _ProfApiErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final res = err.response;
    if (res != null) {
      res.data = normalizeProfApiEnvelope(res.data, res.statusCode);
      handler.next(err);
      return;
    }
    handler.next(err);
  }
}

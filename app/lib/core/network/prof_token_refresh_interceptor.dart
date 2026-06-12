import 'package:dio/dio.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/core/network/prof_auth_refresh_coordinator.dart';

const String _kProfRefreshAttempt = 'prof_refresh_attempt';

/// Handles 401 on the Prof school API by refreshing tokens and retrying once.
///
/// * Uses [ProfAuthRefreshCoordinator.singleFlightRefresh] → [AuthRepository.refreshToken].
/// * On refresh failure: [handleProfUnauthorized401] (logout + navigate).
///
/// Register **after** [ProfRetryInterceptor] so this runs **first** on
/// [DioException] (Dio invokes `onError` in reverse registration order).
class ProfTokenRefreshInterceptor extends Interceptor {
  ProfTokenRefreshInterceptor({required this.dio});

  final Dio dio;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final status = err.response?.statusCode;
    if (status != 401) {
      handler.next(err);
      return;
    }

    if (err.requestOptions.extra['skip_auth_refresh'] == true) {
      await handleProfUnauthorized401();
      handler.next(err);
      return;
    }

    final attempt = err.requestOptions.extra[_kProfRefreshAttempt] as int? ?? 0;
    if (attempt >= 1) {
      await handleProfUnauthorized401();
      handler.next(err);
      return;
    }

    try {
      await ProfAuthRefreshCoordinator.singleFlightRefresh();
      err.requestOptions.extra[_kProfRefreshAttempt] = attempt + 1;
      final response = await dio.fetch(err.requestOptions);
      handler.resolve(response);
    } catch (_) {
      await handleProfUnauthorized401();
      handler.next(err);
    }
  }
}

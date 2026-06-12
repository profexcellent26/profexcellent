import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/cancelled_request_exception.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_account_model.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_payment_model.dart';
import 'package:profexcellent/features/shared/fees/data/models/student_fees_detail_model.dart';
import 'package:profexcellent/locator.dart';

class FeesRepositoryException implements Exception {
  FeesRepositoryException(this.messageKey);
  final String messageKey;
}

class FeesRepository {
  FeesRepository({ProfSchoolApiClient? client})
      : _api = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _api;

  Map<String, dynamic> _asEnvelopeMap(Response response) {
    final data = response.data;
    if (data is! Map) {
      throw FeesRepositoryException('app.error.generic');
    }
    return Map<String, dynamic>.from(data);
  }

  void _ensureOk(Response response, Map<String, dynamic> map) {
    final code = response.statusCode ?? 0;
    if (code >= 400 || map['success'] == false) {
      throw FeesRepositoryException(
        map['message']?.toString() ?? 'app.error.generic',
      );
    }
  }

  String _messageFromDio(DioException e) {
    final d = e.response?.data;
    if (d is Map && d['message'] != null) {
      return d['message'].toString();
    }
    return 'app.error.generic';
  }

  String _normalizeOutgoingMethod(String m) {
    switch (m) {
      case 'transfer':
        return 'bank_transfer';
      default:
        return m;
    }
  }

  /// GET /fees
  Future<({List<FeeAccountModel> items, int lastPage, int currentPage})>
      fetchFeeAccounts({
    String? status,
    String? search,
    int page = 1,
    int perPage = 20,
    CancelToken? cancelToken,
  }) async {
    try {
      final res = await _api.get(
        'fees',
        queryParameters: {
          'page': '$page',
          'per_page': '$perPage',
          if (status != null && status.isNotEmpty) 'status': status,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        cancelToken: cancelToken,
      );
      final map = _asEnvelopeMap(res);
      _ensureOk(res, map);
      dynamic raw = map['data'] ?? map['items'];
      List<dynamic> list = [];
      if (raw is List) {
        list = raw;
      } else if (raw is Map) {
        final m = Map<String, dynamic>.from(raw);
        final inner = m['items'] ?? m['accounts'] ?? m['data'];
        if (inner is List) {
          list = inner;
        }
      }
      final items = list
          .whereType<Map>()
          .map((e) => FeeAccountModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final meta = map['meta'] is Map
          ? Map<String, dynamic>.from(map['meta'] as Map)
          : (raw is Map ? Map<String, dynamic>.from(raw) : null);
      int lastPage = 1;
      int currentPage = page;
      if (meta != null) {
        lastPage =
            int.tryParse('${meta['last_page'] ?? meta['lastPage'] ?? 1}') ?? 1;
        currentPage = int.tryParse(
              '${meta['current_page'] ?? meta['currentPage'] ?? page}',
            ) ??
            page;
      }
      return (items: items, lastPage: lastPage, currentPage: currentPage);
    } on CancelledRequestException {
      rethrow;
    } on FeesRepositoryException {
      rethrow;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const CancelledRequestException();
      }
      throw FeesRepositoryException(_messageFromDio(e));
    }
  }

  /// GET /fees/student/:id
  Future<StudentFeesDetailModel> fetchStudentFees(String studentId) async {
    try {
      final res = await _api.get('fees/student/$studentId');
      final map = _asEnvelopeMap(res);
      _ensureOk(res, map);
      dynamic data = map['data'];
      if (data is! Map) {
        throw FeesRepositoryException('app.error.generic');
      }
      final m = Map<String, dynamic>.from(data);
      if (m['account'] == null && m['student_id'] != null) {
        m['account'] = {
          'id': m['id'] ?? m['fee_account_id'] ?? '',
          'student_id': studentId,
          'student_name': m['student_name'] ?? '',
          'total_due': m['total_due'] ?? 0,
          'total_paid': m['total_paid'] ?? 0,
          'balance': m['balance'] ?? 0,
          'status': m['status'] ?? 'pending',
        };
      }
      return StudentFeesDetailModel.fromJson(m);
    } on FeesRepositoryException {
      rethrow;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const CancelledRequestException();
      }
      throw FeesRepositoryException(_messageFromDio(e));
    }
  }

  /// POST /fees/pay
  Future<FeePaymentModel> recordPayment({
    required String studentId,
    required String feeAccountId,
    required double amount,
    required String method,
    String? reference,
    String? notes,
  }) async {
    try {
      final body = <String, dynamic>{
        'student_id': studentId,
        'fee_account_id': feeAccountId,
        'amount': amount,
        'method': _normalizeOutgoingMethod(method),
        if (reference != null && reference.isNotEmpty) 'reference': reference,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      };
      final res = await _api.post('fees/pay', data: body);
      final map = _asEnvelopeMap(res);
      _ensureOk(res, map);
      final data = map['data'] ?? map['payment'];
      if (data is! Map) {
        throw FeesRepositoryException('app.error.generic');
      }
      return FeePaymentModel.fromJson(Map<String, dynamic>.from(data));
    } on FeesRepositoryException {
      rethrow;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const CancelledRequestException();
      }
      throw FeesRepositoryException(_messageFromDio(e));
    }
  }
}

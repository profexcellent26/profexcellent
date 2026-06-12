import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:profexcellent/core/network/cancelled_request_exception.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_account_model.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_payment_model.dart';
import 'package:profexcellent/features/shared/fees/data/models/student_fees_detail_model.dart';
import 'package:profexcellent/features/shared/fees/data/repositories/fees_repository.dart';

enum FeesUiState { idle, loading, loaded, error, empty }

class FeesProvider extends ChangeNotifier {
  FeesProvider(this._repository);

  final FeesRepository _repository;

  FeesUiState _state = FeesUiState.idle;
  FeesUiState get state => _state;

  String? _listErrorKey;
  String? get listErrorKey => _listErrorKey;

  String? _detailErrorKey;
  String? get detailErrorKey => _detailErrorKey;

  String? _paymentErrorKey;
  String? get paymentErrorKey => _paymentErrorKey;

  bool _listLoading = false;
  bool get listLoading => _listLoading;

  bool _detailLoading = false;
  bool get detailLoading => _detailLoading;

  bool _paymentSubmitting = false;
  bool get paymentSubmitting => _paymentSubmitting;

  List<FeeAccountModel> _accounts = [];
  List<FeeAccountModel> get accounts => List.unmodifiable(_accounts);

  String? _statusFilter;
  String? get statusFilter => _statusFilter;

  String _search = '';
  String get searchQuery => _search;

  int _page = 1;
  int _lastPage = 1;
  int get currentPage => _page;
  int get lastPage => _lastPage;

  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _page < _lastPage;

  StudentFeesDetailModel? _detail;
  StudentFeesDetailModel? get detail => _detail;

  StudentFeesDetailModel? _detailSnapshot;
  final Map<String, (StudentFeesDetailModel, DateTime)> _detailCache = {};
  static const _detailTtl = Duration(minutes: 2);

  List<FeeAccountModel>? _listFirstPageCache;
  int _cachedListLastPage = 1;
  String? _listCacheKey;
  DateTime? _listCacheAt;
  static const _listTtl = Duration(seconds: 45);

  /// Cancels the previous in-flight fees list request (search / filter / page).
  CancelToken? _feeListCancelToken;

  /// Monotonic id so a cancelled request does not clear loading for a newer one.
  int _listLoadId = 0;

  /// Backwards compatible with screens using a single error key for list.
  String? get errorKey => _listErrorKey;

  void _invalidateDetailCache(String studentId) {
    _detailCache.remove(studentId);
  }

  void _invalidateListCache() {
    _listFirstPageCache = null;
    _listCacheKey = null;
    _listCacheAt = null;
  }

  Future<void> loadFeeAccounts({
    String? status,
    String? search,
    int? page,
    bool append = false,
    bool forceRefresh = false,
  }) async {
    _statusFilter = status;
    _search = search ?? _search;
    _listErrorKey = null;
    final targetPage = append ? _page + 1 : (page ?? 1);

    final cacheKey = '${_statusFilter ?? 'all'}|${_search.trim()}';
    if (!append &&
        targetPage == 1 &&
        !forceRefresh &&
        _listFirstPageCache != null &&
        _listCacheKey == cacheKey &&
        _listCacheAt != null &&
        DateTime.now().difference(_listCacheAt!) < _listTtl) {
      _accounts = List.of(_listFirstPageCache!);
      _page = 1;
      _lastPage = _cachedListLastPage;
      _state =
          _accounts.isEmpty ? FeesUiState.empty : FeesUiState.loaded;
      notifyListeners();
      return;
    }

    if (!append) {
      _listLoading = true;
      _page = targetPage;
      _state = FeesUiState.loading;
      notifyListeners();
    } else {
      _loadingMore = true;
      notifyListeners();
    }

    final loadId = ++_listLoadId;
    _feeListCancelToken?.cancel();
    _feeListCancelToken = CancelToken();

    try {
      final r = await _repository.fetchFeeAccounts(
        status: _statusFilter,
        search: _search.isEmpty ? null : _search,
        page: targetPage,
        cancelToken: _feeListCancelToken,
      );
      if (loadId != _listLoadId) return;
      _lastPage = r.lastPage;
      _page = r.currentPage;
      _accounts = append ? [..._accounts, ...r.items] : r.items;
      if (!append && targetPage == 1) {
        _listFirstPageCache = List.of(_accounts);
        _cachedListLastPage = r.lastPage;
        _listCacheKey = cacheKey;
        _listCacheAt = DateTime.now();
      }
      _state =
          _accounts.isEmpty ? FeesUiState.empty : FeesUiState.loaded;
    } on CancelledRequestException {
      if (loadId != _listLoadId) return;
    } on FeesRepositoryException catch (e) {
      if (loadId != _listLoadId) return;
      _listErrorKey = e.messageKey;
      _state = FeesUiState.error;
    } catch (_) {
      if (loadId != _listLoadId) return;
      _listErrorKey = 'app.error.generic';
      _state = FeesUiState.error;
    } finally {
      if (loadId == _listLoadId) {
        _listLoading = false;
        _loadingMore = false;
      }
      notifyListeners();
    }
  }

  Future<void> goToPage(int page) async {
    if (page < 1 || page > _lastPage) return;
    await loadFeeAccounts(
      status: _statusFilter,
      search: _search,
      page: page,
    );
  }

  Future<void> loadStudentFees(
    String studentId, {
    bool forceRefresh = false,
  }) async {
    _detailErrorKey = null;
    if (!forceRefresh) {
      final hit = _detailCache[studentId];
      if (hit != null &&
          DateTime.now().difference(hit.$2) < _detailTtl) {
        _detail = hit.$1;
        _state = FeesUiState.loaded;
        notifyListeners();
        return;
      }
    }
    _detailLoading = true;
    _detail = null;
    notifyListeners();
    try {
      _detail = await _repository.fetchStudentFees(studentId);
      _detailCache[studentId] = (_detail!, DateTime.now());
      _state = FeesUiState.loaded;
    } on FeesRepositoryException catch (e) {
      _detailErrorKey = e.messageKey;
      // Do not set global [_state] to error — it would clear the fees list UX when popping back.
    } catch (_) {
      _detailErrorKey = 'app.error.generic';
    } finally {
      _detailLoading = false;
      notifyListeners();
    }
  }

  Future<FeePaymentModel?> submitPayment({
    required String studentId,
    required String feeAccountId,
    required double amount,
    required String method,
    String? reference,
    String? notes,
  }) async {
    _paymentErrorKey = null;
    if (_detail != null && _detail!.account.id == feeAccountId) {
      _detailSnapshot = _detail;
      _detail = _detail!.applyOptimisticPayment(amount, method);
      _paymentSubmitting = true;
      notifyListeners();
    } else {
      _paymentSubmitting = true;
      notifyListeners();
    }
    try {
      final p = await _repository.recordPayment(
        studentId: studentId,
        feeAccountId: feeAccountId,
        amount: amount,
        method: method,
        reference: reference,
        notes: notes,
      );
      _invalidateDetailCache(studentId);
      _invalidateListCache();
      _detailSnapshot = null;
      await loadStudentFees(studentId, forceRefresh: true);
      return p;
    } on FeesRepositoryException catch (e) {
      _paymentErrorKey = e.messageKey;
      if (_detailSnapshot != null) {
        _detail = _detailSnapshot;
        _detailSnapshot = null;
      }
      return null;
    } catch (_) {
      _paymentErrorKey = 'app.error.generic';
      if (_detailSnapshot != null) {
        _detail = _detailSnapshot;
        _detailSnapshot = null;
      }
      return null;
    } finally {
      _paymentSubmitting = false;
      notifyListeners();
    }
  }

  void clearListError() {
    _listErrorKey = null;
    notifyListeners();
  }

  void clearPaymentError() {
    _paymentErrorKey = null;
    notifyListeners();
  }
}

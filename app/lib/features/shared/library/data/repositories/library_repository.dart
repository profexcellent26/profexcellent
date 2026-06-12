import 'dart:convert';

import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/library/data/models/book_category_model.dart';
import 'package:profexcellent/features/shared/library/data/models/book_issue_model.dart';
import 'package:profexcellent/features/shared/library/data/models/book_model.dart';
import 'package:profexcellent/features/shared/library/data/models/library_settings_model.dart';

class LibraryRepositoryException implements Exception {
  LibraryRepositoryException(this.messageKey);
  final String messageKey;
}

class LibraryRepository {
  String get _base => '${Constants.baseUrl}library/';

  // ── Categories ────────────────────────────────────────────────────────────────

  Future<List<BookCategoryModel>> fetchCategories() async {
    final res = await httpGetWithToken('${_base}categories');
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'categories') ?? _list(map, 'items') ?? [];
    return raw
        .whereType<Map>()
        .map((e) => BookCategoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createCategory(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}categories', body);
    _decode(res.body, res.statusCode, created: true);
  }

  Future<void> updateCategory(String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}categories/$id', body);
    _decode(res.body, res.statusCode);
  }

  // ── Books ─────────────────────────────────────────────────────────────────────

  Future<({List<BookModel> items, int? lastPage, int? currentPage})>
      fetchBooks({
    String? search,
    String? categoryId,
    String? language,
    String? status,
    bool? isDigital,
    int page = 1,
    int perPage = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.isNotEmpty) 'search': search,
      if (categoryId != null && categoryId.isNotEmpty)
        'category_id': categoryId,
      if (language != null && language.isNotEmpty) 'language': language,
      if (status != null && status.isNotEmpty) 'status': status,
      if (isDigital != null) 'is_digital': isDigital ? '1' : '0',
    };
    final uri = Uri.parse('${_base}books').replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'books') ?? [];
    final items = raw
        .whereType<Map>()
        .map((e) => BookModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = map['data'] is Map ? (map['data'] as Map)['meta'] : null;
    return (
      items: items,
      lastPage: meta is Map ? int.tryParse('${meta['last_page'] ?? ''}') : null,
      currentPage:
          meta is Map ? int.tryParse('${meta['current_page'] ?? ''}') : page,
    );
  }

  Future<BookModel> fetchBookById(String id) async {
    final res = await httpGetWithToken('${_base}books/$id');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final bMap = data is Map ? (data['book'] ?? data) : {};
    return BookModel.fromJson(Map<String, dynamic>.from(bMap as Map));
  }

  Future<BookModel> fetchBookByQr(String qrCode) async {
    final res = await httpGetWithToken('${_base}books/qr/$qrCode');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final bMap = data is Map ? (data['book'] ?? data) : {};
    return BookModel.fromJson(Map<String, dynamic>.from(bMap as Map));
  }

  Future<BookModel> createBook(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}books', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final bMap = data is Map ? (data['book'] ?? data) : {};
    return BookModel.fromJson(Map<String, dynamic>.from(bMap as Map));
  }

  Future<BookModel> updateBook(String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}books/$id', body);
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final bMap = data is Map ? (data['book'] ?? data) : {};
    return BookModel.fromJson(Map<String, dynamic>.from(bMap as Map));
  }

  Future<void> deleteBook(String id) async {
    final res = await httpDeleteWithToken('${_base}books/$id', {});
    _decode(res.body, res.statusCode);
  }

  // ── Issues ────────────────────────────────────────────────────────────────────

  Future<BookIssueModel> issueBook(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}issue', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final iMap = data is Map ? (data['issue'] ?? data) : {};
    return BookIssueModel.fromJson(Map<String, dynamic>.from(iMap as Map));
  }

  Future<BookIssueModel> returnBook(
    String issueId,
    String condition,
    String? notes,
  ) async {
    final res = await httpPostWithToken('${_base}return/$issueId', {
      'condition': condition,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final iMap = data is Map ? (data['issue'] ?? data) : {};
    return BookIssueModel.fromJson(Map<String, dynamic>.from(iMap as Map));
  }

  Future<({List<BookIssueModel> items, int? lastPage})> fetchIssues({
    String? status,
    String? borrowerId,
    String? borrowerType,
    int page = 1,
    int perPage = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (status != null && status.isNotEmpty) 'status': status,
      if (borrowerId != null && borrowerId.isNotEmpty)
        'borrower_id': borrowerId,
      if (borrowerType != null && borrowerType.isNotEmpty)
        'borrower_type': borrowerType,
    };
    final uri = Uri.parse('${_base}issues').replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'issues') ?? [];
    final items = raw
        .whereType<Map>()
        .map((e) => BookIssueModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = map['data'] is Map ? (map['data'] as Map)['meta'] : null;
    return (
      items: items,
      lastPage: meta is Map ? int.tryParse('${meta['last_page'] ?? ''}') : null,
    );
  }

  Future<List<BookIssueModel>> fetchOverdueIssues() async {
    final res = await httpGetWithToken('${_base}issues/overdue');
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'issues') ?? [];
    return raw
        .whereType<Map>()
        .map((e) => BookIssueModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<BookIssueModel>> fetchBorrowerHistory(
    String borrowerId,
    String borrowerType,
  ) async {
    final uri = Uri.parse('${_base}borrower/$borrowerId/history')
        .replace(queryParameters: {'borrower_type': borrowerType});
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final raw = _list(map, 'issues') ?? [];
    return raw
        .whereType<Map>()
        .map((e) => BookIssueModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> payFine(String issueId, double amount) async {
    final res = await httpPostWithToken(
      '${_base}fines/$issueId/pay',
      {'amount_paid': amount},
    );
    _decode(res.body, res.statusCode);
  }

  // ── Settings ──────────────────────────────────────────────────────────────────

  Future<LibrarySettingsModel> fetchSettings() async {
    final res = await httpGetWithToken('${_base}settings');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final sMap = data is Map ? (data['settings'] ?? data) : {};
    return LibrarySettingsModel.fromJson(
        Map<String, dynamic>.from(sMap as Map));
  }

  Future<void> saveSettings(
      String schoolId, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}settings/$schoolId', body);
    _decode(res.body, res.statusCode);
  }

  // ── Report ────────────────────────────────────────────────────────────────────

  Future<LibraryReport> fetchReport(int month, int year) async {
    final uri = Uri.parse('${Constants.baseUrl}library/report').replace(
      queryParameters: {'month': '$month', 'year': '$year'},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final rMap = data is Map ? (data['report'] ?? data) : {};
    return LibraryReport.fromJson(Map<String, dynamic>.from(rMap as Map));
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  Map<String, dynamic> _decode(
    String body,
    int statusCode, {
    bool created = false,
  }) {
    final map = jsonDecode(body);
    if (map is! Map<String, dynamic>) {
      throw LibraryRepositoryException('app.error.server');
    }
    final ok = created
        ? (statusCode == 200 || statusCode == 201)
        : statusCode == 200;
    if (!ok || map['success'] != true) {
      throw LibraryRepositoryException('app.error.generic');
    }
    return map;
  }

  List? _list(Map<String, dynamic> map, String key) {
    final data = map['data'];
    if (data is Map && data[key] is List) return data[key] as List;
    if (data is List) return data;
    return null;
  }
}

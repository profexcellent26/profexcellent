import 'dart:convert';

import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/platform_stats_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/revenue_stats_model.dart';
import 'package:profexcellent/features/admin/super_admin/data/models/school_overview_model.dart';

class SuperAdminRepositoryException implements Exception {
  SuperAdminRepositoryException(this.messageKey);
  final String messageKey;
}

class SuperAdminPage<T> {
  const SuperAdminPage({required this.items, this.lastPage = 1});
  final List<T> items;
  final int lastPage;
}

class SuperAdminRepository {
  static const _base = 'api/super-admin/';

  Map<String, dynamic> _decode(String body, int status) {
    if (status >= 400) {
      Map<String, dynamic> err = {};
      try {
        err = jsonDecode(body) as Map<String, dynamic>;
      } catch (_) {}
      throw SuperAdminRepositoryException(
        err['message_key']?.toString() ??
            err['message']?.toString() ??
            'app.error.generic',
      );
    }
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Map<String, dynamic> _payload(Map<String, dynamic> root) {
    final d = root['data'];
    if (d is Map<String, dynamic>) {
      return d;
    }
    return root;
  }

  // ── Dashboard ─────────────────────────────────────────────────────────────────

  Future<PlatformStatsModel> loadDashboard() async {
    final res = await httpGetWithToken('${_base}dashboard');
    final root = _decode(res.body, res.statusCode);
    return PlatformStatsModel.fromJson(_payload(root));
  }

  // ── Schools ───────────────────────────────────────────────────────────────────

  Future<SuperAdminPage<SchoolOverviewModel>> loadSchools({
    String? status,
    String? planId,
    String? search,
    int page = 1,
  }) async {
    final uri = Uri(
      path: '${_base}schools',
      queryParameters: {
        if (status != null) 'status': status,
        if (planId != null) 'plan_id': planId,
        if (search != null && search.isNotEmpty) 'search': search,
        'page': '$page',
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final root = _decode(res.body, res.statusCode);
    final list = root['data'] ?? [];
    final meta = root['meta'];
    final last = meta is Map
        ? int.tryParse('${meta['last_page'] ?? 1}') ?? 1
        : int.tryParse('${root['last_page'] ?? 1}') ?? 1;
    return SuperAdminPage(
      items: (list as List)
          .whereType<Map>()
          .map((e) =>
              SchoolOverviewModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      lastPage: last,
    );
  }

  Future<Map<String, dynamic>> loadSchoolDetail(String id) async {
    final res = await httpGetWithToken('${_base}schools/$id');
    final root = _decode(res.body, res.statusCode);
    return _payload(root);
  }

  Future<void> updateSchoolStatus(
      String id, String status, String reason) async {
    final res = await httpPutWithToken('${_base}schools/$id/status', {
      'status': status,
      'reason': reason,
    });
    _decode(res.body, res.statusCode);
  }

  Future<void> changeSchoolPlan(
      String id, String planId, String? overrideUntil) async {
    final res = await httpPutWithToken('${_base}schools/$id/plan', {
      'plan_id': planId,
      if (overrideUntil != null) 'override_until': overrideUntil,
    });
    _decode(res.body, res.statusCode);
  }

  // ── Subscriptions ─────────────────────────────────────────────────────────────

  Future<SuperAdminPage<Map<String, dynamic>>> loadSubscriptions({
    String? status,
    int? expiringInDays,
    int page = 1,
  }) async {
    final uri = Uri(
      path: '${_base}subscriptions',
      queryParameters: {
        if (status != null) 'status': status,
        if (expiringInDays != null)
          'expiring_in_days': '$expiringInDays',
        'page': '$page',
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final root = _decode(res.body, res.statusCode);
    final list = root['data'] ?? [];
    final meta = root['meta'];
    final last = meta is Map
        ? int.tryParse('${meta['last_page'] ?? 1}') ?? 1
        : int.tryParse('${root['last_page'] ?? 1}') ?? 1;
    return SuperAdminPage(
      items: (list as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      lastPage: last,
    );
  }

  Future<void> updateSubscription(
      String id, Map<String, dynamic> data) async {
    final res =
        await httpPutWithToken('${_base}subscriptions/$id', data);
    _decode(res.body, res.statusCode);
  }

  Future<void> createManualSubscription(
      Map<String, dynamic> data) async {
    final res =
        await httpPostWithToken('${_base}subscriptions/manual', data);
    _decode(res.body, res.statusCode);
  }

  // ── Revenue ───────────────────────────────────────────────────────────────────

  Future<RevenueStatsModel> loadRevenue(int year, int month) async {
    final res = await httpGetWithToken(
        '${_base}revenue?year=$year&month=$month');
    final root = _decode(res.body, res.statusCode);
    return RevenueStatsModel.fromJson(_payload(root));
  }

  // ── Plans ─────────────────────────────────────────────────────────────────────

  Future<List<PlanModel>> loadPlans() async {
    final res = await httpGetWithToken('${_base}plans');
    final root = _decode(res.body, res.statusCode);
    final raw = root['data'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => PlanModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createPlan(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}plans', body);
    _decode(res.body, res.statusCode);
  }

  Future<void> updatePlan(String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}plans/$id', body);
    _decode(res.body, res.statusCode);
  }

  Future<void> deletePlan(String id) async {
    final res = await httpDeleteWithToken('${_base}plans/$id', {});
    _decode(res.body, res.statusCode);
  }
}

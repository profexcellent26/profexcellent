import 'dart:convert';

import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/plan_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_invoice_model.dart';
import 'package:profexcellent/features/shared/subscriptions/data/models/subscription_model.dart';

class SubscriptionRepositoryException implements Exception {
  SubscriptionRepositoryException(this.messageKey);
  final String messageKey;
}

class SubscriptionPage<T> {
  const SubscriptionPage({required this.items, this.lastPage = 1});
  final List<T> items;
  final int lastPage;
}

class SubscriptionRepository {
  static const _subBase = 'api/subscription/';

  Map<String, dynamic> _decode(String body, int status) {
    if (status >= 400) {
      Map<String, dynamic> err = {};
      try {
        err = jsonDecode(body) as Map<String, dynamic>;
      } catch (_) {}
      throw SubscriptionRepositoryException(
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

  // ── Subscription ─────────────────────────────────────────────────────────────

  Future<SubscriptionModel> loadCurrentSubscription(String schoolId) async {
    final res =
        await httpGetWithToken('${_subBase}current?school_id=$schoolId');
    final root = _decode(res.body, res.statusCode);
    return SubscriptionModel.fromJson(_payload(root));
  }

  Future<List<PlanModel>> loadAvailablePlans() async {
    final res = await httpGetWithToken('${_subBase}plans');
    final root = _decode(res.body, res.statusCode);
    final raw = root['data'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => PlanModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SubscriptionModel> upgradePlan({
    required String planId,
    required String billingPeriod,
    required String paymentMethod,
    String? paymentToken,
  }) async {
    final body = {
      'plan_id': planId,
      'billing_period': billingPeriod,
      'payment_method': paymentMethod,
      if (paymentToken != null) 'payment_token': paymentToken,
    };
    final res = await httpPostWithToken('${_subBase}upgrade', body);
    final root = _decode(res.body, res.statusCode);
    final inner = _payload(root);
    final sub = inner['subscription'] ?? inner;
    return SubscriptionModel.fromJson(sub as Map<String, dynamic>);
  }

  Future<SubscriptionPage<SubscriptionInvoiceModel>> loadInvoices(
    String schoolId, {
    int page = 1,
  }) async {
    final res = await httpGetWithToken(
        '${_subBase}invoices?school_id=$schoolId&page=$page');
    final root = _decode(res.body, res.statusCode);
    final list = root['data'] ?? [];
    final meta = root['meta'];
    final last = meta is Map
        ? int.tryParse('${meta['last_page'] ?? 1}') ?? 1
        : int.tryParse('${root['last_page'] ?? 1}') ?? 1;
    final items = (list as List)
        .whereType<Map>()
        .map((e) => SubscriptionInvoiceModel.fromJson(
            Map<String, dynamic>.from(e)))
        .toList();
    return SubscriptionPage(
      items: items,
      lastPage: last,
    );
  }

  bool checkFeatureAccess(String featureKey, SubscriptionModel? sub) {
    if (sub == null) return false;
    if (sub.isTrial) return true;
    if (sub.isExpired || sub.isSuspended) return false;
    return sub.plan.hasFeature(featureKey);
  }
}

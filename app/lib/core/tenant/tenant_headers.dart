import 'package:profexcellent/core/tenant/school_tenant_context.dart';
import 'package:profexcellent/locator.dart';

/// Applies optional `x-school-id` to a header map (used by [http_handler]).
Map<String, String> applySchoolTenantHeaders(Map<String, String> headers) {
  try {
    return locator<SchoolTenantContext>().mergeInto(headers);
  } catch (_) {
    return headers;
  }
}

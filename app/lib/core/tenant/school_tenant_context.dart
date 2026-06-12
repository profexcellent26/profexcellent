import 'package:shared_preferences/shared_preferences.dart';

/// Holds the active SaaS school (tenant) for API calls.
///
/// When [schoolId] is set, all HTTP/Dio requests include header `x-school-id`.
/// The current Rocket LMS backend ignores unknown headers; your PHP API should
/// read this header (and still validate tenant from JWT server-side).
class SchoolTenantContext {
  static const _prefsKey = 'prof_school_id';

  String? _schoolId;
  String? get schoolId => _schoolId;

  /// Load persisted tenant (call once at startup after [locatorSetup]).
  Future<void> restoreFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _schoolId = prefs.getString(_prefsKey);
  }

  /// Set active school and persist. Pass null to clear.
  Future<void> setSchoolId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null || id.isEmpty) {
      _schoolId = null;
      await prefs.remove(_prefsKey);
      return;
    }
    _schoolId = id;
    await prefs.setString(_prefsKey, id);
  }

  Map<String, String> mergeInto(Map<String, String> headers) {
    final id = _schoolId;
    if (id == null || id.isEmpty) return headers;
    return {...headers, 'x-school-id': id};
  }
}

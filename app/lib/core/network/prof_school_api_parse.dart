/// Helpers for [ProfSchoolApiClient] JSON envelopes:
/// `{ success, data: { niveaux: [...] } }` vs `{ success, data: [...] }`.
List<Map<String, dynamic>>? parseProfSchoolDataList(
  dynamic responseEnvelope, [
  String? keyInData,
]) {
  if (responseEnvelope is! Map) return null;
  final data = responseEnvelope['data'];
  if (keyInData != null) {
    if (data is! Map) return null;
    final inner = data[keyInData];
    if (inner is! List) return null;
    return inner
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
  if (data is List) {
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
  return null;
}

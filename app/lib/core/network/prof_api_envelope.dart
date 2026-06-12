import 'dart:convert';

/// Normalizes JSON API payloads toward a consistent envelope:
/// `{ success, message, data, meta }`.
///
/// Missing keys are filled; existing shapes are preserved so repositories
/// can keep reading `data`, `items`, nested `meta`, etc.
Map<String, dynamic> normalizeProfApiEnvelope(
  dynamic raw,
  int? statusCode,
) {
  final ok = statusCode != null && statusCode >= 200 && statusCode < 300;

  dynamic parsed = raw;
  if (parsed is String) {
    try {
      parsed = jsonDecode(parsed);
    } catch (_) {
      return {
        'success': false,
        'message': 'app.error.generic',
        'data': null,
        'meta': <String, dynamic>{},
      };
    }
  }

  if (parsed is! Map) {
    return {
      'success': ok,
      'message': null,
      'data': parsed,
      'meta': <String, dynamic>{},
    };
  }

  final m = Map<String, dynamic>.from(parsed);
  if (!m.containsKey('success')) {
    m['success'] = ok;
  }

  if (!m.containsKey('message')) {
    m['message'] = m['message_key'] ?? m['error'];
  }

  dynamic meta = m['meta'];
  if (meta == null) {
    m['meta'] = <String, dynamic>{};
  } else if (meta is Map) {
    m['meta'] = Map<String, dynamic>.from(meta);
  } else {
    m['meta'] = <String, dynamic>{'value': meta};
  }

  return m;
}

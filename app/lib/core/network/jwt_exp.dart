import 'dart:convert';

/// Reads the JWT `exp` claim as **UTC Unix seconds**, or `null` if the token
/// is not a standard 3-part JWT or has no `exp`.
///
/// Used only for client-side proactive refresh hints; does **not** verify the signature.
int? readJwtExpUnixSeconds(String token) {
  final t = token.trim();
  if (t.isEmpty) return null;
  final parts = t.split('.');
  if (parts.length != 3) return null;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final bytes = base64Url.decode(normalized);
    final map = jsonDecode(utf8.decode(bytes));
    if (map is! Map<String, dynamic>) return null;
    final exp = map['exp'];
    if (exp is int) return exp;
    if (exp is num) return exp.toInt();
    return null;
  } catch (_) {
    return null;
  }
}

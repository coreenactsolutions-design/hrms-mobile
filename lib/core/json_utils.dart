// Helpers for reading the HRMS backend's loosely-typed JSON payloads.
//
// The web client receives camelCase rows straight from PostgreSQL, but field
// names vary a little between endpoints (`employeeCode` vs `employeeId`,
// `netPayableSalary` vs `finalPay`). Every reader here is defensive: a missing
// or null field yields a sensible fallback instead of throwing.

String asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  if (value is String) return value.trim();
  if (value is num || value is bool) return value.toString();
  return fallback;
}

String firstNonEmpty(List<dynamic> candidates, [String fallback = '']) {
  for (final candidate in candidates) {
    final value = asString(candidate);
    if (value.isNotEmpty && value != 'null' && value != 'undefined') return value;
  }
  return fallback;
}

double asDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final cleaned = value.replaceAll(',', '').replaceAll('₹', '').trim();
    return double.tryParse(cleaned) ?? fallback;
  }
  return fallback;
}

int asInt(dynamic value, [int fallback = 0]) => asDouble(value, fallback.toDouble()).round();

bool asBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.toLowerCase().trim();
    if (v == 'true' || v == '1' || v == 'yes') return true;
    if (v == 'false' || v == '0' || v == 'no') return false;
  }
  return fallback;
}

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> asMapList(dynamic value) {
  if (value is List) {
    return value.map(asMap).where((row) => row.isNotEmpty).toList();
  }
  if (value is Map) {
    final map = asMap(value);
    for (final key in const ['items', 'data', 'rows', 'records']) {
      if (map[key] is List) return asMapList(map[key]);
    }
  }
  return const [];
}

/// Unwraps the backend envelope: `{ success, data, message }` -> `data`.
dynamic unwrapData(dynamic payload) {
  if (payload is Map) {
    final map = asMap(payload);
    if (map.containsKey('data') && map['data'] != null) return map['data'];
    return map;
  }
  return payload;
}

/// Pulls a human-readable message out of an error body, trying the shapes the
/// Express/Render backend uses: `{ error: '...' }`, `{ error: { message } }`,
/// `{ message: '...' }`, or a bare string.
String? errorFromPayload(dynamic payload) {
  if (payload == null) return null;
  if (payload is String) {
    final trimmed = payload.trim();
    return trimmed.isEmpty || trimmed == '[object Object]' ? null : trimmed;
  }
  if (payload is Map) {
    final map = asMap(payload);
    for (final key in const ['error', 'message', 'detail']) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is Map) {
        final nested = errorFromPayload(value);
        if (nested != null) return nested;
      }
    }
  }
  return null;
}

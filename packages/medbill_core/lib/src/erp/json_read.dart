/// Flexible JSON helpers for the live mobile API.
///
/// Field names are not fully documented, so readers accept common aliases.
library;

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return {
      for (final entry in value.entries) entry.key.toString(): entry.value,
    };
  }
  return <String, dynamic>{};
}

List<dynamic> asList(dynamic value, {List<String> keys = const []}) {
  if (value is List) {
    return value;
  }
  final map = asMap(value);
  if (map.isEmpty) {
    return const [];
  }
  for (final key in [
    ...keys,
    'data',
    'items',
    'rows',
    'result',
    'results',
    'records',
    'list',
  ]) {
    final nested = map[key];
    if (nested is List) {
      return nested;
    }
    if (nested is Map) {
      final inner = asList(nested, keys: keys);
      if (inner.isNotEmpty) {
        return inner;
      }
    }
  }
  return const [];
}

dynamic firstValue(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    if (map.containsKey(key) && map[key] != null) {
      return map[key];
    }
    final lower = key.toLowerCase();
    for (final entry in map.entries) {
      if (entry.key.toLowerCase() == lower && entry.value != null) {
        return entry.value;
      }
    }
  }
  return null;
}

String readString(
  Map<String, dynamic> map,
  List<String> keys, {
  String fallback = '',
}) {
  final value = firstValue(map, keys);
  if (value == null) {
    return fallback;
  }
  final text = value.toString().trim();
  return text.isEmpty ? fallback : text;
}

double readDouble(
  Map<String, dynamic> map,
  List<String> keys, {
  double fallback = 0,
}) {
  final value = firstValue(map, keys);
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    final cleaned = value.replaceAll(',', '').replaceAll('₹', '').trim();
    return double.tryParse(cleaned) ?? fallback;
  }
  return fallback;
}

int readInt(Map<String, dynamic> map, List<String> keys, {int fallback = 0}) {
  return readDouble(map, keys, fallback: fallback.toDouble()).round();
}

bool readBool(
  Map<String, dynamic> map,
  List<String> keys, {
  bool fallback = false,
}) {
  final value = firstValue(map, keys);
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true' ||
        normalized == 'ok' ||
        normalized == 'yes' ||
        normalized == '1' ||
        normalized == 'success') {
      return true;
    }
    if (normalized == 'false' ||
        normalized == 'no' ||
        normalized == '0' ||
        normalized == 'error') {
      return false;
    }
  }
  return fallback;
}

DateTime? readDate(Map<String, dynamic> map, List<String> keys) {
  final value = firstValue(map, keys);
  return parseDate(value);
}

DateTime? parseDate(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is DateTime) {
    return value;
  }
  if (value is int) {
    if (value > 1000000000000) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (value > 1000000000) {
      return DateTime.fromMillisecondsSinceEpoch(value * 1000);
    }
  }
  final text = value.toString().trim();
  if (text.isEmpty) {
    return null;
  }
  final iso = DateTime.tryParse(text);
  if (iso != null) {
    return iso;
  }
  final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})');
  final match = dmy.firstMatch(text);
  if (match != null) {
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    var year = int.parse(match.group(3)!);
    if (year < 100) {
      year += 2000;
    }
    return DateTime(year, month, day);
  }
  return null;
}

String? readSessionToken(dynamic payload) {
  if (payload is String && payload.trim().isNotEmpty) {
    return payload.trim();
  }
  final map = asMap(payload);
  final direct = readString(map, const [
    'session',
    'token',
    'access_token',
    'accessToken',
    'bearer',
    'session_id',
    'sessionId',
    'auth_token',
    'authToken',
  ]);
  if (direct.isNotEmpty) {
    return direct;
  }
  for (final key in ['data', 'result', 'user', 'auth']) {
    final nested = map[key];
    if (nested != null) {
      final token = readSessionToken(nested);
      if (token != null) {
        return token;
      }
    }
  }
  return null;
}

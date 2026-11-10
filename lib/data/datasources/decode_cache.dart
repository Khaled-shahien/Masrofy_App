import 'dart:convert';

/// Memoizes decoded Hive records by key and raw JSON string (AUDIT M-9).
///
/// Every box change triggers a full snapshot read for each watching cubit.
/// Decoding is dominated by local `DateTime` construction (a time-zone
/// lookup per field), so re-decoding thousands of unchanged records on every
/// write caused multi-hundred-millisecond main-isolate stalls. A record is
/// decoded again only when its stored string changes; entries for deleted
/// keys are dropped on the next read.
class DecodeCache<T> {
  DecodeCache(this._decode);

  final T Function(Map<String, dynamic> json) _decode;
  final Map<Object, ({String raw, T value})> _entries = {};

  /// Decodes all [records] (key → raw JSON), reusing cached values.
  /// Throws [FormatException] for records that are not valid JSON maps.
  List<T> decodeAll(Map<dynamic, String> records) {
    final result = <T>[];
    final seen = <Object>{};
    for (final MapEntry(:key, :value) in records.entries) {
      final cacheKey = key as Object;
      seen.add(cacheKey);
      final cached = _entries[cacheKey];
      if (cached != null &&
          (identical(cached.raw, value) || cached.raw == value)) {
        result.add(cached.value);
        continue;
      }
      final decoded = _decodeRaw(value);
      _entries[cacheKey] = (raw: value, value: decoded);
      result.add(decoded);
    }
    if (seen.length != _entries.length) {
      _entries.removeWhere((key, _) => !seen.contains(key));
    }
    return result;
  }

  /// Forgets everything (e.g. after the box is cleared or replaced).
  void clear() => _entries.clear();

  T _decodeRaw(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Stored record must be a JSON map.');
    }
    return _decode(decoded);
  }
}

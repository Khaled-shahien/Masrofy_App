/// Converts a feature record to and from its JSON storage representation.
class RecordCodec<T> {
  const RecordCodec({
    required this.idOf,
    required this.toJson,
    required this.fromJson,
  });

  final String Function(T record) idOf;
  final Map<String, dynamic> Function(T record) toJson;

  /// Must throw [FormatException] for invalid records.
  final T Function(Map<String, dynamic> json) fromJson;
}

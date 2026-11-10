import 'dart:convert';

/// Decodes a JSON object string for tests.
Map<String, dynamic> decodeJsonMap(String source) =>
    jsonDecode(source) as Map<String, dynamic>;

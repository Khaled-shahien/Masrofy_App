import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/decode_cache.dart';

void main() {
  test('decodes each record once until its stored string changes', () {
    var decodes = 0;
    final cache = DecodeCache<String>((json) {
      decodes++;
      return json['v']! as String;
    });

    expect(cache.decodeAll({'a': '{"v":"1"}', 'b': '{"v":"2"}'}), ['1', '2']);
    expect(decodes, 2);

    expect(cache.decodeAll({'a': '{"v":"1"}', 'b': '{"v":"2"}'}), ['1', '2']);
    expect(decodes, 2, reason: 'unchanged records are reused');

    expect(cache.decodeAll({'a': '{"v":"1"}', 'b': '{"v":"3"}'}), ['1', '3']);
    expect(decodes, 3, reason: 'only the changed record is decoded');
  });

  test('forgets deleted keys and surfaces malformed records', () {
    final cache = DecodeCache<String>((json) => json['v']! as String);
    cache.decodeAll({'a': '{"v":"1"}', 'b': '{"v":"2"}'});

    expect(cache.decodeAll({'b': '{"v":"2"}'}), ['2']);
    expect(() => cache.decodeAll({'c': '[1]'}), throwsFormatException);
  });
}

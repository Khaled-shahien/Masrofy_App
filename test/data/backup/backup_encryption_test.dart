import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/backup/backup_encryption.dart';

// Low iteration count keeps pure-Dart PBKDF2 fast in tests; the count is
// stored in each file, so decryption honors whatever the file says.
BackupEncryption _encryption() =>
    BackupEncryption(iterations: BackupEncryption.minIterations);

Uint8List _bytes(String text) => Uint8List.fromList(utf8.encode(text));

Map<String, dynamic> _envelope(Uint8List bytes) =>
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

Uint8List _encode(Map<String, dynamic> json) =>
    Uint8List.fromList(utf8.encode(jsonEncode(json)));

Map<String, dynamic> _map(Object? value) => value! as Map<String, dynamic>;

Matcher _fails(BackupEncryptionFailure failure) => throwsA(
  isA<BackupEncryptionException>().having((e) => e.failure, 'failure', failure),
);

void main() {
  const secret = '{"data":"ميزانية 1,250.50 ج.م"}';

  test('round-trips and never contains the plaintext or passphrase', () async {
    final encrypted = await _encryption().encrypt(_bytes(secret), 'sesame-42');
    final text = utf8.decode(encrypted);

    expect(BackupEncryption.isEncrypted(encrypted), isTrue);
    expect(BackupEncryption.isEncrypted(_bytes(secret)), isFalse);
    expect(text, isNot(contains('1,250')));
    expect(text, isNot(contains('sesame')));
    final envelope = _envelope(encrypted);
    expect(envelope['kdf'], containsPair('name', 'pbkdf2-hmac-sha256'));
    expect(envelope['cipher'], containsPair('name', 'aes-256-gcm'));

    final clear = await _encryption().decrypt(encrypted, 'sesame-42');
    expect(utf8.decode(clear), secret);
  });

  test('fresh salt and nonce every time', () async {
    final a = _envelope(
      await _encryption().encrypt(_bytes(secret), 'p@ssw0rd'),
    );
    final b = _envelope(
      await _encryption().encrypt(_bytes(secret), 'p@ssw0rd'),
    );
    expect(_map(a['kdf'])['salt'], isNot(_map(b['kdf'])['salt']));
    expect(_map(a['cipher'])['nonce'], isNot(_map(b['cipher'])['nonce']));
    expect(a['data'], isNot(b['data']));
  });

  test('wrong passphrase and modified data are both rejected', () async {
    final encrypted = await _encryption().encrypt(_bytes(secret), 'right-one');
    await expectLater(
      _encryption().decrypt(encrypted, 'wrong-one'),
      _fails(BackupEncryptionFailure.wrongPassphraseOrTampered),
    );

    final envelope = _envelope(encrypted);
    final data = base64Decode(envelope['data'] as String)..[0] ^= 0x01;
    envelope['data'] = base64Encode(data);
    await expectLater(
      _encryption().decrypt(_encode(envelope), 'right-one'),
      _fails(BackupEncryptionFailure.wrongPassphraseOrTampered),
    );
  });

  test('new files use at least the recommended key stretching', () async {
    // OWASP, PBKDF2-HMAC-SHA256.
    expect(BackupEncryption().iterations, greaterThanOrEqualTo(600000));
  });

  test('a file made with fewer rounds still opens', () async {
    final older = BackupEncryption(iterations: 3100);
    final file = await older.encrypt(_bytes(secret), 'pw-12345');
    expect(await _encryption().decrypt(file, 'pw-12345'), _bytes(secret));
  });

  test('headers are authenticated: weakening iterations fails', () async {
    final strong = BackupEncryption(iterations: 2000, random: Random(1));
    final envelope = _envelope(
      await strong.encrypt(_bytes(secret), 'pw-12345'),
    );
    (envelope['kdf'] as Map)['iterations'] = 1000;
    await expectLater(
      _encryption().decrypt(_encode(envelope), 'pw-12345'),
      _fails(BackupEncryptionFailure.wrongPassphraseOrTampered),
    );
  });

  test('rejects malformed and out-of-bounds envelopes', () async {
    final good = _envelope(
      await _encryption().encrypt(_bytes(secret), 'pw-12345'),
    );
    final cases = <Map<String, dynamic>>[
      {...good, 'version': 2},
      {
        ...good,
        'cipher': {'name': 'des', 'nonce': _map(good['cipher'])['nonce']},
      },
      {
        ...good,
        'kdf': {...good['kdf'] as Map<String, dynamic>, 'iterations': 10},
      },
      {
        ...good,
        'kdf': {...good['kdf'] as Map<String, dynamic>, 'iterations': 99999999},
      },
      {...good, 'data': 'AAAA'},
      {...good}..remove('kdf'),
    ];
    for (final envelope in cases) {
      await expectLater(
        _encryption().decrypt(_encode(envelope), 'pw-12345'),
        _fails(BackupEncryptionFailure.malformed),
      );
    }
  });
}

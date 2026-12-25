import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Why an encrypted backup could not be opened.
enum BackupEncryptionFailure {
  /// The passphrase is wrong or the file was modified (GCM tag mismatch).
  wrongPassphraseOrTampered,

  /// The envelope is not a supported encrypted backup.
  malformed,
}

class BackupEncryptionException implements Exception {
  const BackupEncryptionException(this.failure);

  final BackupEncryptionFailure failure;

  @override
  String toString() => 'BackupEncryptionException($failure)';
}

/// Passphrase-protected backup envelope (DECISIONS D-009, resolved by D-032).
///
/// ```json
/// {"format": "masrofy-encrypted-backup", "version": 1,
///  "kdf": {"name": "pbkdf2-hmac-sha256", "iterations": 600000, "salt": b64},
///  "cipher": {"name": "aes-256-gcm", "nonce": b64},
///  "data": b64(ciphertext || 16-byte tag)}
/// ```
///
/// The key is derived from the passphrase with PBKDF2-HMAC-SHA256 and a
/// random 16-byte salt; the backup JSON is sealed with AES-256-GCM and a
/// random 96-bit nonce. Every header field is bound as associated data, so
/// changing iterations, salt or names makes decryption fail instead of
/// silently weakening it. The passphrase itself is never stored anywhere.
class BackupEncryption {
  BackupEncryption({
    this.iterations = defaultIterations,
    Random? random,
  }) : _random = random ?? Random.secure();

  static const format = 'masrofy-encrypted-backup';
  static const version = 1;

  /// OWASP's guidance for PBKDF2-HMAC-SHA256. Stored per file, so files made
  /// with the earlier 310,000 rounds still open (DECISIONS D-032, D-051).
  static const defaultIterations = 600000;

  /// Bounds accepted when opening a file, so a crafted header can neither
  /// skip key stretching nor stall the app for minutes.
  static const minIterations = 1000;
  static const maxIterations = 5000000;

  /// Shortest passphrase the UI accepts.
  static const minPassphraseLength = 8;

  final int iterations;
  final Random _random;

  /// Whether [bytes] look like an encrypted envelope (cheap check).
  static bool isEncrypted(Uint8List bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes));
      return json is Map && json['format'] == format;
    } on Object {
      return false;
    }
  }

  Future<Uint8List> encrypt(Uint8List plaintext, String passphrase) async {
    final salt = _bytes(16);
    final nonce = _bytes(12);
    final header = <String, Object>{
      'format': format,
      'version': version,
      'kdf': {
        'name': 'pbkdf2-hmac-sha256',
        'iterations': iterations,
        'salt': base64Encode(salt),
      },
      'cipher': {'name': 'aes-256-gcm', 'nonce': base64Encode(nonce)},
    };
    final key = await _deriveKey(passphrase, salt, iterations);
    final box = await AesGcm.with256bits().encrypt(
      plaintext,
      secretKey: key,
      nonce: nonce,
      aad: _aad(header),
    );
    final envelope = {
      ...header,
      'data': base64Encode([...box.cipherText, ...box.mac.bytes]),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }

  Future<Uint8List> decrypt(Uint8List envelopeBytes, String passphrase) async {
    final Map<String, Object?> envelope;
    final Uint8List salt;
    final Uint8List nonce;
    final Uint8List data;
    final int rounds;
    try {
      final decoded = jsonDecode(utf8.decode(envelopeBytes));
      envelope = Map<String, Object?>.from(decoded as Map);
      final kdf = Map<String, Object?>.from(envelope['kdf']! as Map);
      final cipher = Map<String, Object?>.from(envelope['cipher']! as Map);
      if (envelope['format'] != format ||
          envelope['version'] != version ||
          kdf['name'] != 'pbkdf2-hmac-sha256' ||
          cipher['name'] != 'aes-256-gcm') {
        throw const FormatException('Unsupported envelope.');
      }
      rounds = kdf['iterations']! as int;
      salt = base64Decode(kdf['salt']! as String);
      nonce = base64Decode(cipher['nonce']! as String);
      data = base64Decode(envelope['data']! as String);
      if (rounds < minIterations ||
          rounds > maxIterations ||
          salt.length < 16 ||
          nonce.length != 12 ||
          data.length < 16) {
        throw const FormatException('Invalid envelope parameters.');
      }
    } on Object {
      throw const BackupEncryptionException(BackupEncryptionFailure.malformed);
    }

    final header = <String, Object?>{
      for (final key in ['format', 'version', 'kdf', 'cipher'])
        key: envelope[key],
    };
    final key = await _deriveKey(passphrase, salt, rounds);
    try {
      final clear = await AesGcm.with256bits().decrypt(
        SecretBox(
          data.sublist(0, data.length - 16),
          nonce: nonce,
          mac: Mac(data.sublist(data.length - 16)),
        ),
        secretKey: key,
        aad: _aad(header),
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const BackupEncryptionException(
        BackupEncryptionFailure.wrongPassphraseOrTampered,
      );
    }
  }

  Future<SecretKey> _deriveKey(String passphrase, List<int> salt, int rounds) {
    return Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: rounds,
      bits: 256,
    ).deriveKeyFromPassword(password: passphrase, nonce: salt);
  }

  /// Canonical associated data: the header without the ciphertext.
  List<int> _aad(Map<String, Object?> header) => utf8.encode(
    jsonEncode({
      'format': header['format'],
      'version': header['version'],
      'kdf': header['kdf'],
      'cipher': header['cipher'],
    }),
  );

  Uint8List _bytes(int length) => Uint8List.fromList([
    for (var i = 0; i < length; i++) _random.nextInt(256),
  ]);
}

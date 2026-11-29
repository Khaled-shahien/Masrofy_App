import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/data/receipts/receipt_service.dart';
import 'package:masrofy/data/receipts/receipt_store.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';

class _FakePicker implements ReceiptPicker {
  _FakePicker(this.next);

  Uint8List? next;

  @override
  Future<Uint8List?> pick(ReceiptSource source) async => next;
}

bool _contains(Uint8List haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        continue outer;
      }
    }
    return true;
  }
  return false;
}

void main() {
  late InMemoryReceiptFiles files;
  late InMemorySecureValueStore keys;
  late EncryptedReceiptStore store;
  final photo = Uint8List.fromList([
    for (var i = 0; i < 2000; i++) (i * 7) % 256,
  ]);

  setUp(() {
    files = InMemoryReceiptFiles();
    keys = InMemorySecureValueStore();
    store = EncryptedReceiptStore(files: files, keys: keys, random: Random(3));
  });

  test('photos are encrypted at rest and read back exactly', () async {
    final id = await store.save(photo);
    expect(id, matches(RegExp(r'^rcpt_[0-9a-f]{32}$')));
    final sealed = files.files.values.single;
    expect(_contains(sealed, photo.sublist(0, 64)), isFalse);
    expect(await store.read(id), photo);
    expect(await store.ids(), {id});
    // A fresh store instance (app restart) reads with the stored key.
    final again = EncryptedReceiptStore(files: files, keys: keys);
    expect(await again.read(id), photo);
  });

  test('tampered, swapped or unknown files are treated as missing', () async {
    final a = await store.save(photo);
    final b = await store.save(Uint8List.fromList([1, 2, 3]));
    // Swap the two files: the ID is authenticated, so neither opens.
    final fileA = files.files['$a.rcpt']!;
    files.files['$a.rcpt'] = files.files['$b.rcpt']!;
    files.files['$b.rcpt'] = fileA;
    expect(await store.read(a), isNull);
    expect(await store.read(b), isNull);

    final c = await store.save(photo);
    files.files['$c.rcpt']![40] ^= 1;
    expect(await store.read(c), isNull);

    expect(await store.read('rcpt_unknown'), isNull);
    expect(await store.read('../../etc/passwd'), isNull);
  });

  test('size limit, delete-all and orphan clean-up', () async {
    await expectLater(
      store.save(Uint8List(maxReceiptBytes + 1)),
      throwsA(isA<ReceiptTooLargeException>()),
    );
    final kept = await store.save(photo);
    final orphan = await store.save(photo);
    expect(await removeOrphanReceipts(store, {kept}), 1);
    expect(await store.ids(), {kept});
    expect(await store.read(orphan), isNull);

    await store.deleteAll();
    expect(files.files, isEmpty);
    expect(await keys.read('receipt_key_v1'), isNull);
  });

  test('the service stores picked photos and ignores a cancel', () async {
    final picker = _FakePicker(photo);
    final service = ReceiptService(store: store, picker: picker);
    final id = await service.pickAndStore(ReceiptSource.camera);
    expect(await service.read(id!), photo);
    picker.next = null;
    expect(await service.pickAndStore(ReceiptSource.gallery), isNull);
    expect(const UnsupportedReceiptStore().isSupported, isFalse);
  });

  test('a transaction keeps its receipt ID through storage', () {
    final transaction = FinancialTransaction(
      id: 't',
      type: TransactionType.expense,
      amount: const Money.minor(100),
      categoryId: 'food',
      date: DateTime(2026, 11, 3),
      receiptId: 'rcpt_00112233445566778899aabbccddeeff',
      createdAt: DateTime(2026, 11, 3),
      updatedAt: DateTime(2026, 11, 3),
    );
    final json = FinancialTransactionModel.fromDomain(transaction).toJson();
    expect(FinancialTransactionModel.fromJson(json).toDomain(), transaction);
    expect(
      FinancialTransactionModel.fromDomain(
        transaction.copyWith(clearReceiptId: true),
      ).toJson(),
      isNot(contains('receiptId')),
    );
  });
}

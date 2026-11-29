import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_usecases.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  late InMemoryRecordStore<Account> accounts;
  late InMemoryRecordStore<AccountMovement> movements;
  late List<FinancialTransaction> transactions;
  late AccountService service;
  var ids = 0;
  final now = DateTime(2026, 11, 29, 10);

  setUp(() {
    accounts = InMemoryRecordStore<Account>((a) => a.id);
    movements = InMemoryRecordStore<AccountMovement>((m) => m.id);
    transactions = [];
    ids = 0;
    service = AccountService(
      accounts: accounts,
      movements: movements,
      transactions: () async => transactions,
      debts: () async => const <Debt>[],
      generateId: () => 'id-${ids++}',
      now: () => now,
    );
  });

  Future<Account> add(String name, {AccountKind kind = AccountKind.cash}) =>
      service.saveAccount(
        name: name,
        kind: kind,
        openingBalance: Money.fromMajor(100),
        colorValue: 0,
        iconKey: 'payments',
      );

  test('seeds one cash account only on an empty install', () async {
    await service.ensureDefaultAccount(cashName: 'كاش');
    await service.ensureDefaultAccount(cashName: 'كاش');

    final all = await accounts.getAll();
    expect(all.single.id, LegacyAccountIds.cash);
    expect(all.single.name, 'كاش');
  });

  test('validates names and keeps credit limits for cards only', () async {
    await expectLater(
      add('   '),
      throwsA(
        isA<AccountValidationException>().having(
          (e) => e.reason,
          'reason',
          AccountFailureReason.invalidName,
        ),
      ),
    );
    final cash = await service.saveAccount(
      name: ' Wallet ',
      kind: AccountKind.cash,
      openingBalance: Money.zero,
      creditLimit: Money.fromMajor(5000),
      colorValue: 0,
      iconKey: 'payments',
    );
    expect(cash.name, 'Wallet');
    expect(cash.creditLimit, isNull);

    final card = await service.saveAccount(
      id: cash.id,
      name: 'Card',
      kind: AccountKind.creditCard,
      openingBalance: Money.fromMajor(-200),
      creditLimit: Money.fromMajor(5000),
      colorValue: 0,
      iconKey: 'credit_card',
    );
    expect(card.id, cash.id);
    expect(card.creditLimit, Money.fromMajor(5000));
    expect(card.createdAt, cash.createdAt);
  });

  test('transfers need two different, active accounts', () async {
    final a = await add('A');
    final b = await add('B');

    await expectLater(
      service.recordTransfer(
        fromAccountId: a.id,
        toAccountId: a.id,
        amount: Money.fromMajor(5),
        date: now,
      ),
      throwsA(isA<AccountValidationException>()),
    );
    await service.setArchived(b.id, archived: true);
    await expectLater(
      service.recordTransfer(
        fromAccountId: a.id,
        toAccountId: b.id,
        amount: Money.fromMajor(5),
        date: now,
      ),
      throwsA(
        isA<AccountValidationException>().having(
          (e) => e.reason,
          'reason',
          AccountFailureReason.archivedAccount,
        ),
      ),
    );
    await service.setArchived(b.id, archived: false);

    await service.recordTransfer(
      fromAccountId: a.id,
      toAccountId: b.id,
      amount: Money.fromMajor(5),
      date: now,
      note: '  rent share ',
    );
    final movement = (await movements.getAll()).single;
    expect(movement.kind, MovementKind.transfer);
    expect(movement.note, 'rent share');
    expect(movement.isWellFormed, isTrue);
  });

  test('editing a transfer keeps its ID and creation time', () async {
    final a = await add('A');
    final b = await add('B');
    await service.recordTransfer(
      fromAccountId: a.id,
      toAccountId: b.id,
      amount: Money.fromMajor(5),
      date: now,
    );
    final original = (await movements.getAll()).single;

    await service.recordTransfer(
      id: original.id,
      fromAccountId: b.id,
      toAccountId: a.id,
      amount: Money.fromMajor(7),
      date: now,
    );

    final edited = (await movements.getAll()).single;
    expect(edited.id, original.id);
    expect(edited.amount, Money.fromMajor(7));
    expect(edited.fromAccountId, b.id);
    expect(edited.createdAt, original.createdAt);
  });

  test('reconcile records the signed difference or nothing', () async {
    final a = await add('A');

    expect(
      await service.reconcile(
        accountId: a.id,
        currentBalance: Money.fromMajor(100),
        actualBalance: Money.fromMajor(100),
        date: now,
      ),
      isFalse,
    );
    expect(await movements.getAll(), isEmpty);

    await service.reconcile(
      accountId: a.id,
      currentBalance: Money.fromMajor(100),
      actualBalance: const Money.minor(7550),
      date: now,
      reason: 'Forgot a taxi',
    );
    final down = (await movements.getAll()).single;
    expect(down.kind, MovementKind.adjustment);
    expect(down.fromAccountId, a.id);
    expect(down.toAccountId, isNull);
    expect(down.amount, const Money.minor(2450));
    expect(down.effectOn(a.id), const Money.minor(-2450));
  });

  test('accounts with history cannot be deleted, only archived', () async {
    final a = await add('A');
    final b = await add('B');
    transactions.add(
      FinancialTransaction(
        id: 't',
        type: TransactionType.expense,
        amount: Money.fromMajor(1),
        categoryId: 'c',
        date: now,
        accountId: a.id,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await expectLater(
      service.deleteAccount(a.id),
      throwsA(
        isA<AccountValidationException>().having(
          (e) => e.reason,
          'reason',
          AccountFailureReason.accountInUse,
        ),
      ),
    );
    await service.deleteAccount(b.id);
    expect((await accounts.getAll()).single.id, a.id);
  });

  test('deleting an account clears optional references first', () async {
    final cleared = <String>[];
    final withCleanup = AccountService(
      accounts: accounts,
      movements: movements,
      transactions: () async => transactions,
      debts: () async => const <Debt>[],
      generateId: () => 'id-${ids++}',
      clearReferences: (id) async => cleared.add(id),
    );
    final a = await add('A');

    await withCleanup.deleteAccount(a.id);

    expect(cleared, [a.id]);
    expect(await accounts.getAll(), isEmpty);
  });
}

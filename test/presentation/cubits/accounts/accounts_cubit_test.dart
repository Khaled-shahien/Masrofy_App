import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/cubits/accounts/accounts_cubit.dart';

import '../../../support/accounts_test_support.dart';

void main() {
  test('computes balances and reacts to transfers and adjustments', () async {
    final transactions = StreamController<List<FinancialTransaction>>();
    final cubit = testAccountsCubit(
      watchTransactions: () => transactions.stream,
    );
    addTearDown(cubit.close);
    addTearDown(transactions.close);

    transactions.add([
      FinancialTransaction(
        id: 't',
        type: TransactionType.income,
        amount: Money.fromMajor(1000),
        categoryId: 'c',
        date: DateTime(2026, 11),
        accountId: LegacyAccountIds.cash,
        createdAt: DateTime(2026, 11),
        updatedAt: DateTime(2026, 11),
      ),
    ]);
    await pumpEventQueue();
    expect(cubit.state.status, AccountsStatus.ready);
    expect(cubit.state.overview.available, Money.fromMajor(1000));

    expect(
      await cubit.transfer(
        fromAccountId: LegacyAccountIds.cash,
        toAccountId: LegacyAccountIds.vodafoneCash,
        amount: Money.fromMajor(400),
        date: DateTime(2026, 11, 2),
      ),
      isTrue,
    );
    await pumpEventQueue();
    expect(
      cubit.state.overview.byId(LegacyAccountIds.vodafoneCash)!.balance,
      Money.fromMajor(400),
    );
    expect(cubit.state.overview.available, Money.fromMajor(1000));

    expect(
      await cubit.reconcile(
        accountId: LegacyAccountIds.cash,
        actualBalance: Money.fromMajor(550),
      ),
      isTrue,
    );
    await pumpEventQueue();
    expect(
      cubit.state.overview.byId(LegacyAccountIds.cash)!.balance,
      Money.fromMajor(550),
    );
    expect(cubit.state.movements, hasLength(2));
  });

  test('maps validation errors to typed failures', () async {
    final cubit = testAccountsCubit();
    addTearDown(cubit.close);
    await pumpEventQueue();

    final ok = await cubit.transfer(
      fromAccountId: LegacyAccountIds.cash,
      toAccountId: LegacyAccountIds.cash,
      amount: Money.fromMajor(1),
      date: DateTime(2026),
    );

    expect(ok, isFalse);
    expect(cubit.state.failure, AccountsFailure.sameAccount);
  });

  test('deleted movements can be restored with undo', () async {
    final cubit = testAccountsCubit();
    addTearDown(cubit.close);
    await pumpEventQueue();
    await cubit.transfer(
      fromAccountId: LegacyAccountIds.cash,
      toAccountId: LegacyAccountIds.instaPay,
      amount: Money.fromMajor(3),
      date: DateTime(2026),
    );
    await pumpEventQueue();
    final id = cubit.state.movements.single.id;

    final removed = await cubit.deleteMovement(id);
    await pumpEventQueue();
    expect(cubit.state.movements, isEmpty);

    await cubit.restoreMovement(removed!);
    await pumpEventQueue();
    expect(cubit.state.movements.single.id, id);
  });
}

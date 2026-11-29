import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/models/feature_record_codecs.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/savings_goal.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';

final _date = DateTime(2026, 11, 29);

void main() {
  test('every feature record round-trips through JSON', () {
    final account = Account(
      id: 'card',
      name: 'CIB Visa',
      kind: AccountKind.creditCard,
      presetId: 'credit_card',
      openingBalance: Money.fromMajor(-150.25),
      creditLimit: Money.fromMajor(20000),
      colorValue: 0xFF37474F,
      iconKey: 'credit_card',
      sortOrder: 3,
      includeInTotal: false,
      note: 'statement on the 5th',
      createdAt: _date,
      updatedAt: _date,
    );
    final movement = AccountMovement(
      id: 'm',
      kind: MovementKind.adjustment,
      amount: Money.fromMajor(10),
      toAccountId: 'card',
      date: _date,
      note: 'fix',
      createdAt: _date,
      updatedAt: _date,
    );
    final debt = Debt(
      id: 'd',
      personName: 'خالد',
      direction: DebtDirection.iOwe,
      dueDate: DateTime(2026, 12, 31),
      entries: [
        DebtEntry(
          id: 'e',
          kind: DebtEntryKind.principal,
          amount: Money.fromMajor(500),
          date: _date,
          accountId: 'card',
        ),
      ],
      createdAt: _date,
      updatedAt: _date,
    );
    final goal = SavingsGoal(
      id: 'g',
      name: 'Laptop',
      target: Money.fromMajor(30000),
      iconKey: 'laptop',
      colorValue: 1,
      deadline: DateTime(2027, 6),
      linkedAccountId: 'card',
      entries: [
        GoalEntry(id: '1', amount: Money.fromMajor(1000), date: _date),
        GoalEntry(id: '2', amount: Money.fromMajor(-200), date: _date),
      ],
      createdAt: _date,
      updatedAt: _date,
    );
    final rule = RecurringPayment(
      id: 'r',
      title: 'Installment',
      type: TransactionType.expense,
      amount: Money.fromMajor(1250),
      categoryId: 'c',
      accountId: 'card',
      frequency: RecurrenceFrequency.monthly,
      interval: 2,
      startDate: DateTime(2026, 1, 31),
      occurrenceLimit: 12,
      skippedDates: [DateTime(2026, 3, 31)],
      isPaused: true,
      createdAt: _date,
      updatedAt: _date,
    );

    expect(
      FeatureRecordCodecs.account.fromJson(
        FeatureRecordCodecs.account.toJson(account),
      ),
      account,
    );
    expect(
      FeatureRecordCodecs.movement.fromJson(
        FeatureRecordCodecs.movement.toJson(movement),
      ),
      movement,
    );
    expect(
      FeatureRecordCodecs.debt.fromJson(FeatureRecordCodecs.debt.toJson(debt)),
      debt,
    );
    expect(
      FeatureRecordCodecs.goal.fromJson(FeatureRecordCodecs.goal.toJson(goal)),
      goal,
    );
    expect(
      FeatureRecordCodecs.recurring.fromJson(
        FeatureRecordCodecs.recurring.toJson(rule),
      ),
      rule,
    );
  });

  test('rejects malformed records so they can be quarantined', () {
    Map<String, dynamic> movement() => <String, dynamic>{
      'id': 'm',
      'kind': 'transfer',
      'amountMinor': 100,
      'fromAccountId': 'a',
      'toAccountId': 'b',
      'date': '2026-11-29T00:00:00.000',
      'createdAt': '2026-11-29T00:00:00.000',
      'updatedAt': '2026-11-29T00:00:00.000',
    };
    expect(
      FeatureRecordCodecs.movement.fromJson(movement()).amount.minorUnits,
      100,
    );
    for (final broken in [
      movement()..['toAccountId'] = 'a',
      movement()..['amountMinor'] = -5,
      movement()..['amountMinor'] = 1.5,
      movement()..['kind'] = 'teleport',
      movement()..remove('date'),
    ]) {
      expect(
        () => FeatureRecordCodecs.movement.fromJson(broken),
        throwsFormatException,
      );
    }
  });

  test('transactions read the legacy wallet field as an account ID', () {
    final legacy = FinancialTransactionModel.fromJson({
      'id': 't',
      'type': 'expense',
      'amountMinor': 100,
      'categoryId': 'c',
      'date': '2026-11-29T00:00:00.000',
      'wallet': 'vodafoneCash',
    });
    expect(legacy.accountId, LegacyAccountIds.vodafoneCash);
    expect(legacy.toJson(), containsPair('accountId', 'acc_vodafone_cash'));
    expect(legacy.toJson(), isNot(contains('wallet')));
    expect(legacy.toJson(), isNot(contains('recurringId')));

    expect(
      () => FinancialTransactionModel.fromJson({
        'id': 't',
        'type': 'expense',
        'amountMinor': 100,
        'categoryId': 'c',
        'date': '2026-11-29T00:00:00.000',
        'wallet': 'bitcoin',
      }),
      throwsFormatException,
    );
  });
}

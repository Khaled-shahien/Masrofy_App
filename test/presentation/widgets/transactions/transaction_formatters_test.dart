import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/presentation/widgets/transactions/transaction_formatters.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  test('obscures money and transaction amounts without changing values', () {
    final transaction = FinancialTransaction(
      id: 'tx',
      type: TransactionType.expense,
      amount: Money.fromMajor(125),
      categoryId: 'food',
      date: DateTime(2026, 7, 12),
      createdAt: DateTime(2026, 7, 12),
      updatedAt: DateTime(2026, 7, 12),
    );

    expect(formatMoney(Money.fromMajor(125), obscure: true), maskedAmountText);
    expect(
      formatTransactionAmount(transaction, obscure: true),
      '- $maskedAmountText',
    );
    expect(transaction.amount, Money.fromMajor(125));
  });

  test('shows piasters only for fractional amounts', () {
    final whole = formatMoney(
      Money.fromMajor(1200),
      localeName: 'en',
      currencySymbol: 'EGP',
    );
    final fractional = formatMoney(
      Money.fromMajor(12.5),
      localeName: 'en',
      currencySymbol: 'EGP',
    );
    expect(whole, contains('1,200'));
    expect(whole, isNot(contains('.')));
    expect(fractional, contains('12.50'));
  });

  test('formats Arabic amounts with the Egyptian locale', () {
    final text = formatMoney(Money.fromMajor(12.5), localeName: 'ar');
    expect(text, contains('ج.م'));
    // Two decimals are kept; the digits depend on intl's ar_EG data.
    expect(
      RegExp(r'[0-9٠-٩]{2}$|[0-9٠-٩]{2}\s').hasMatch(text) ||
          text.contains('٫'),
      isTrue,
    );
  });
}

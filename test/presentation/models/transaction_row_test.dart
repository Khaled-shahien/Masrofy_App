import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/models/transaction_row.dart';

void main() {
  final day = DateTime(2026, 12, 20);
  FinancialTransaction entry(
    String id,
    num amount, {
    String category = 'food',
    String? group,
  }) => FinancialTransaction(
    id: id,
    type: TransactionType.expense,
    amount: Money.fromMajor(amount),
    categoryId: category,
    splitGroupId: group,
    date: day,
    createdAt: day,
    updatedAt: day,
  );

  test('joins split parts where the first one stood, in receipt order', () {
    final rows = groupSplitParts([
      entry('a', 1),
      entry('s_p2', 30, category: 'home', group: 's'),
      entry('s_p1', 20, category: 'clothes', group: 's'),
      entry('b', 2),
      entry('s_p0', 10, group: 's'),
    ]);
    expect(rows.map((row) => row.first.id), ['a', 's_p0', 'b']);
    expect(rows[1].amount, Money.fromMajor(60));
    expect(rows[1].categoryIds, ['food', 'clothes', 'home']);
  });

  test('two purchases are never joined, nor two parts of one category', () {
    final rows = groupSplitParts([
      entry('s_p0', 10, group: 's'),
      entry('s_p1', 5, group: 's'),
      entry('t_p0', 7, group: 't'),
    ]);
    expect(rows, hasLength(2));
    expect(rows.first.categoryIds, ['food']);
    expect(rows.first.amount, Money.fromMajor(15));
  });
}

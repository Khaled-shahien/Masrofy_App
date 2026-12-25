import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/transactions/frequent_entries.dart';
import 'package:masrofy/domain/usecases/transactions/quick_entry.dart';
import 'package:masrofy/domain/value_objects/money.dart';

/// A Friday.
final _now = DateTime(2026, 12, 25, 14, 30);

QuickEntryVocabulary _vocabulary({Map<String, String> learned = const {}}) =>
    QuickEntryVocabulary(
      learned: learned,
      categories: const [
        (
          id: 'expense_food_drink',
          type: TransactionType.expense,
          names: ['أكل وشرب', 'Food & drink'],
        ),
        (
          id: 'expense_cafes_restaurants',
          type: TransactionType.expense,
          names: ['كافيهات ومطاعم', 'Cafes & restaurants'],
        ),
        (
          id: 'expense_transport',
          type: TransactionType.expense,
          names: ['مواصلات', 'Transport'],
        ),
        (id: 'gym', type: TransactionType.expense, names: ['الجيم']),
        (
          id: 'income_salary',
          type: TransactionType.income,
          names: ['مرتب', 'Salary'],
        ),
      ],
      accounts: const [
        (id: 'cash', names: ['كاش', 'Cash', 'نقدي']),
        (id: 'vodafone', names: ['فودافون كاش', 'Vodafone Cash']),
        (id: 'insta', names: ['إنستاباي', 'InstaPay']),
      ],
    );

QuickEntry _parse(String line, {Map<String, String> learned = const {}}) =>
    parseQuickEntry(
      line,
      vocabulary: _vocabulary(learned: learned),
      now: _now,
    );

FinancialTransaction _entry(
  String id, {
  required String? note,
  String categoryId = 'food',
  int daysAgo = 1,
  int amount = 45,
  String? recurringId,
  String? splitGroupId,
}) {
  final date = _now.subtract(Duration(days: daysAgo));
  return FinancialTransaction(
    id: id,
    type: TransactionType.expense,
    amount: Money.fromMajor(amount),
    categoryId: categoryId,
    date: date,
    createdAt: date,
    updatedAt: date,
    note: note,
    recurringId: recurringId,
    splitGroupId: splitGroupId,
  );
}

void main() {
  group('parseQuickEntry', () {
    test('reads amount, account, day and category from one line', () {
      expect(
        _parse('قهوة ٤٥ كاش امبارح'),
        QuickEntry(
          amount: Money.fromMajor(45),
          type: TransactionType.expense,
          categoryId: 'expense_cafes_restaurants',
          accountId: 'cash',
          date: DateTime(2026, 12, 24),
          note: 'قهوة',
        ),
      );
      expect(
        _parse('coffee 45 cash yesterday'),
        QuickEntry(
          amount: Money.fromMajor(45),
          type: TransactionType.expense,
          categoryId: 'expense_cafes_restaurants',
          accountId: 'cash',
          date: DateTime(2026, 12, 24),
          note: 'coffee',
        ),
      );
    });

    test('leaves what it does not know empty', () {
      expect(_parse(''), const QuickEntry());
      expect(_parse('هدية ماما'), const QuickEntry(note: 'هدية ماما'));
      expect(_parse('250'), QuickEntry(amount: Money.fromMajor(250)));
    });

    test('reads every way of writing an amount', () {
      for (final (line, amount) in [
        ('قهوة ١٢٫٥', const Money.minor(1250)),
        ('قهوة 1,500', Money.fromMajor(1500)),
        ('قهوة ٤٥ج', Money.fromMajor(45)),
        ('قهوة 45 جنيه', Money.fromMajor(45)),
        ('قهوة ب45 ج.م', Money.fromMajor(45)),
        ('مرتب 14 ألف', Money.fromMajor(14000)),
        ('salary 1.5k', Money.fromMajor(1500)),
        ('coffee EGP 45', Money.fromMajor(45)),
      ]) {
        expect(_parse(line).amount, amount, reason: line);
      }
    });

    test('tells a price from a count', () {
      expect(_parse('2 قهوة 90').amount, Money.fromMajor(90));
      expect(_parse('2 قهوة 90').note, '2 قهوة');
      // The number with a currency word wins even when it is smaller.
      expect(_parse('شارع 90 قهوة 45 جنيه').amount, Money.fromMajor(45));
      expect(_parse('7up').amount, isNull);
    });

    test('ignores amounts the app cannot store', () {
      expect(_parse('قهوة 0').amount, isNull);
      expect(_parse('قهوة 9999 مليون').amount, isNull);
    });

    test('reads days in both languages', () {
      for (final (line, day) in [
        ('قهوة النهارده', DateTime(2026, 12, 25)),
        ('قهوة أول امبارح', DateTime(2026, 12, 23)),
        ('قهوة من يومين', DateTime(2026, 12, 23)),
        ('قهوة من ٣ أيام', DateTime(2026, 12, 22)),
        ('coffee 3 days ago', DateTime(2026, 12, 22)),
        ('قهوة يوم الخميس', DateTime(2026, 12, 24)),
        ('coffee on monday', DateTime(2026, 12, 21)),
        ('قهوة 1/12', DateTime(2026, 12)),
        // A day later than today was last year.
        ('قهوة 30/12', DateTime(2025, 12, 30)),
      ]) {
        final entry = _parse(line);
        expect(entry.date, day, reason: line);
        expect(entry.amount, isNull, reason: line);
        expect(entry.note, anyOf('قهوة', 'coffee'), reason: line);
      }
      expect(_parse('قهوة 45/99').date, isNull);
    });

    test('finds accounts by full name, first word and joined letters', () {
      expect(_parse('قهوة 45 فودافون كاش').accountId, 'vodafone');
      expect(_parse('قهوة 45 فودافون').accountId, 'vodafone');
      expect(_parse('قهوة 45 بالكاش').accountId, 'cash');
      final entry = _parse('قهوة 45 من انستاباي');
      expect(entry.accountId, 'insta');
      expect(entry.note, 'قهوة');
    });

    test('knows income by its words or its category', () {
      final salary = _parse('قبضت المرتب 14000');
      expect(salary.type, TransactionType.income);
      expect(salary.categoryId, 'income_salary');
      expect(_parse('salary 14000').type, TransactionType.income);
      expect(_parse('+500 من ماما').type, TransactionType.income);
      // An income word never lands in an expense category.
      expect(_parse('استلمت مواصلات 50').categoryId, isNull);
    });

    test('drops a note that only repeats the category', () {
      final entry = _parse('مواصلات 20');
      expect(entry.categoryId, 'expense_transport');
      expect(entry.note, isNull);
    });

    test('prefers what the user chose before over the word lists', () {
      expect(
        _parse('قهوه 45', learned: {'قهوه': 'expense_food_drink'}).categoryId,
        'expense_food_drink',
      );
      expect(
        _parse(
          'قهوة مع احمد 45',
          learned: {'قهوه': 'expense_food_drink'},
        ).categoryId,
        'expense_food_drink',
      );
      // A category deleted or hidden since is not offered.
      expect(
        _parse('قهوة 45', learned: {'قهوه': 'gone'}).categoryId,
        'expense_cafes_restaurants',
      );
    });

    test("finds the user's own categories", () {
      expect(_parse('جيم 300').categoryId, 'gym');
    });
  });

  test('learnedCategories keeps the latest choice and skips splits', () {
    expect(
      learnedCategories([
        _entry('new', note: 'قهوة', categoryId: 'cafe'),
        _entry('old', note: 'قهوه', daysAgo: 9),
        _entry('split', note: 'كارفور', splitGroupId: 'g'),
        _entry('none', note: null),
        _entry('blank', note: '  '),
      ]),
      {'قهوه': 'cafe'},
    );
  });

  group('frequentEntries', () {
    test('offers entries repeated with the same words and amount', () {
      final entries = frequentEntries([
        _entry('a1', note: 'قهوة'),
        _entry('a2', note: 'قهوه', daysAgo: 3),
        _entry('b1', note: 'مترو', amount: 10),
        _entry('b2', note: 'مترو', amount: 10, daysAgo: 2),
        _entry('b3', note: 'مترو', amount: 10, daysAgo: 4),
        _entry('once', note: 'سينما'),
        // The same habit at a rarer price is not a second suggestion.
        _entry('other-price-1', note: 'قهوة', amount: 60),
        _entry('other-price-2', note: 'قهوة', amount: 60, daysAgo: 5),
        _entry('a3', note: 'قهوة', daysAgo: 6),
      ], now: _now);
      expect(entries.map((e) => e.id), ['a1', 'b1']);
    });

    test('leaves out bills, splits, old and unnamed entries', () {
      final entries = frequentEntries([
        for (final day in [1, 2]) ...[
          _entry('bill$day', note: 'نت', recurringId: 'r', daysAgo: day),
          _entry('split$day', note: 'سوق', splitGroupId: 'g', daysAgo: day),
          _entry('old$day', note: 'قديم', daysAgo: 90 + day),
          _entry('plain$day', note: null, daysAgo: day),
        ],
      ], now: _now);
      expect(entries, isEmpty);
    });
  });
}

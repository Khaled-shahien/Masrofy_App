import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/text/numeral_normalizer.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  group('Money arithmetic', () {
    test('sums fractional amounts exactly', () {
      // 0.1 + 0.2 != 0.3 with doubles; with minor units it is exact.
      final total = Money.sum([Money.fromMajor(0.1), Money.fromMajor(0.2)]);
      expect(total, Money.fromMajor(0.3));
      expect(total.minorUnits, 30);

      final many = Money.sum(List.filled(1000, Money.fromMajor(0.01)));
      expect(many, Money.fromMajor(10));
    });

    test('fromMajor rounds to the nearest piaster', () {
      expect(Money.fromMajor(12.345).minorUnits, anyOf(1234, 1235));
      expect(Money.fromMajor(12.5).minorUnits, 1250);
      expect(Money.fromMajor(-3.006).minorUnits, -301);
      expect(() => Money.fromMajor(double.nan), throwsArgumentError);
      expect(() => Money.fromMajor(double.infinity), throwsArgumentError);
    });

    test('compares, negates and computes ratios', () {
      final a = Money.fromMajor(50);
      final b = Money.fromMajor(200);
      expect(a < b, isTrue);
      expect(b - a, Money.fromMajor(150));
      expect((-a).isNegative, isTrue);
      expect(a.ratioTo(b), 0.25);
      expect(a.ratioTo(Money.zero), 0);
      expect(Money.fromMajor(12.5).hasFraction, isTrue);
      expect(Money.fromMajor(12).hasFraction, isFalse);
    });

    test('toInputString round-trips through tryParse', () {
      for (final minor in [0, 1, 5, 10, 50, 1250, 1205, 120000, 99999999999]) {
        final money = Money.minor(minor);
        expect(Money.tryParse(money.toInputString()), money, reason: '$minor');
      }
      expect(Money.fromMajor(12.5).toInputString(), '12.5');
      expect(Money.fromMajor(12.05).toInputString(), '12.05');
      expect(Money.fromMajor(1200).toInputString(), '1200');
    });

    test('toFixedString always prints two decimals', () {
      expect(Money.fromMajor(1200).toFixedString(), '1200.00');
      expect(const Money.minor(5).toFixedString(), '0.05');
      expect(const Money.minor(-1250).toFixedString(), '-12.50');
    });
  });

  group('Money.tryParse', () {
    Money? parse(String text) => Money.tryParse(text);

    test('parses plain and decimal ASCII input', () {
      expect(parse('150'), const Money.minor(15000));
      expect(parse('12.5'), const Money.minor(1250));
      expect(parse('12.05'), const Money.minor(1205));
      expect(parse('.5'), const Money.minor(50));
      expect(parse('12.'), const Money.minor(1200));
      expect(parse('  7  '), const Money.minor(700));
    });

    test('treats comma as a thousands separator, never as a decimal', () {
      expect(parse('1,500'), Money.fromMajor(1500));
      expect(parse('1,234,567.89'), const Money.minor(123456789));
      expect(parse('1 500'), Money.fromMajor(1500));
      expect(parse('1,5'), isNull);
      expect(parse('15,00'), isNull);
    });

    test('accepts Arabic-Indic digits and separators', () {
      expect(parse('١٥٠'), Money.fromMajor(150));
      expect(parse('١٢٫٥'), const Money.minor(1250));
      expect(parse('١٬٥٠٠'), Money.fromMajor(1500));
      expect(parse('۲۵'), Money.fromMajor(25));
    });

    test('rejects invalid, non-finite and out-of-range input', () {
      for (final text in [
        '',
        ' ',
        'abc',
        'NaN',
        'Infinity',
        '1e3',
        '12.345',
        '1.2.3',
        '--5',
        '0x10',
        '1000000000',
      ]) {
        expect(parse(text), isNull, reason: text);
      }
      expect(parse('999999999.99'), Money.maxInput);
    });

    test('handles signs', () {
      expect(parse('-5'), isNull);
      expect(parse('+5'), Money.fromMajor(5));
      expect(Money.tryParse('-5', allowNegative: true), Money.fromMajor(-5));
      expect(Money.tryParse('−5', allowNegative: true), Money.fromMajor(-5));
    });
  });

  test('normalizeDigits maps both Arabic digit sets to ASCII', () {
    expect(normalizeDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    expect(normalizeDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    expect(normalizeDigits('PIN ١٢34'), 'PIN 1234');
  });
}

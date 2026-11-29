import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/recurring/recurrence_schedule.dart';
import 'package:masrofy/domain/value_objects/money.dart';

RecurringPayment _rule({
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
  DateTime? start,
  int interval = 1,
  DateTime? end,
  int? limit,
  List<DateTime> skipped = const [],
}) => RecurringPayment(
  id: 'r1',
  title: 'Rent',
  type: TransactionType.expense,
  amount: Money.fromMajor(3000),
  categoryId: 'c',
  frequency: frequency,
  interval: interval,
  startDate: start ?? DateTime(2026, 1, 31),
  endDate: end,
  occurrenceLimit: limit,
  skippedDates: skipped,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  test(
    'monthly dates clamp to the last day and recover after short months',
    () {
      final rule = _rule();
      expect(
        [for (var i = 0; i < 4; i++) RecurrenceSchedule.occurrenceAt(rule, i)],
        [
          DateTime(2026, 1, 31),
          DateTime(2026, 2, 28),
          DateTime(2026, 3, 31),
          DateTime(2026, 4, 30),
        ],
      );
    },
  );

  test('leap years, yearly and every-two-months schedules', () {
    final leap = _rule(
      frequency: RecurrenceFrequency.yearly,
      start: DateTime(2024, 2, 29),
    );
    expect(RecurrenceSchedule.occurrenceAt(leap, 1), DateTime(2025, 2, 28));
    expect(RecurrenceSchedule.occurrenceAt(leap, 4), DateTime(2028, 2, 29));

    final bimonthly = _rule(start: DateTime(2026, 11, 15), interval: 2);
    expect(
      RecurrenceSchedule.occurrenceAt(bimonthly, 1),
      DateTime(2027, 1, 15),
    );
  });

  test('weekly dates stay on the same weekday across Egypt DST changes', () {
    // Egypt's clocks move forward at 00:00 on the last Friday of April, so
    // that midnight does not exist; only the calendar date matters.
    final rule = _rule(
      frequency: RecurrenceFrequency.weekly,
      start: DateTime(2026, 4, 17, 23, 30),
    );
    final dates = [
      for (var i = 0; i < 3; i++) RecurrenceSchedule.occurrenceAt(rule, i),
    ];
    expect(dates, [
      DateTime(2026, 4, 17),
      DateTime(2026, 4, 24),
      DateTime(2026, 5),
    ]);
    expect(
      dates.every((d) => d.weekday == dates.first.weekday),
      isTrue,
    );
  });

  test('enumeration honors end date and occurrence limit', () {
    expect(
      RecurrenceSchedule.occurrencesUntil(
        _rule(start: DateTime(2026, 1, 10), limit: 3),
        DateTime(2027),
      ),
      [DateTime(2026, 1, 10), DateTime(2026, 2, 10), DateTime(2026, 3, 10)],
    );
    expect(
      RecurrenceSchedule.occurrencesUntil(
        _rule(start: DateTime(2026, 1, 10), end: DateTime(2026, 2, 10)),
        DateTime(2027),
      ),
      hasLength(2),
    );
  });

  test('next open occurrence skips paid and skipped dates', () {
    final rule = _rule(
      start: DateTime(2026, 1, 5),
      skipped: [DateTime(2026, 2, 5)],
      limit: 3,
    );
    final paid = {DateTime(2026, 1, 5)};
    expect(
      RecurrenceSchedule.nextOpenOccurrence(rule, isPaid: paid.contains),
      DateTime(2026, 3, 5),
    );
    paid.add(DateTime(2026, 3, 5));
    expect(
      RecurrenceSchedule.nextOpenOccurrence(rule, isPaid: paid.contains),
      isNull,
    );
  });

  test('paid occurrence IDs are deterministic (idempotent marking)', () {
    expect(
      RecurrenceSchedule.transactionIdFor('r1', DateTime(2026, 3, 5, 18)),
      'rec_r1_20260305',
    );
    expect(
      RecurrenceSchedule.transactionIdFor('r1', DateTime(2026, 3, 5)),
      RecurrenceSchedule.transactionIdFor('r1', DateTime(2026, 3, 5, 9)),
    );
  });
}

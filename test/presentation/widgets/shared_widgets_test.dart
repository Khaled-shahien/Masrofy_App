import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/widgets/day_change_builder.dart';
import 'package:masrofy/presentation/widgets/forms/visual_option_pickers.dart';
import 'package:masrofy/presentation/widgets/loading_skeleton.dart';
import 'package:masrofy/presentation/widgets/money_text.dart';
import 'package:masrofy/presentation/widgets/transactions/transaction_formatters.dart';

Widget _app(Widget child, {bool reducedMotion = false}) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
      child: Scaffold(body: child),
    ),
  ),
);

void main() {
  group('AnimatedMoneyText', () {
    testWidgets('starts at the value, counts on change, ends exactly', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(AnimatedMoneyText(Money.fromMajor(100))),
      );
      expect(find.textContaining('100'), findsOneWidget);

      await tester.pumpWidget(
        _app(const AnimatedMoneyText(Money.minor(90050))),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.textContaining('900.50'), findsNothing);
      // Screen readers get the final amount straight away.
      expect(find.bySemanticsLabel(RegExp('900.50')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.textContaining('900.50'), findsOneWidget);
    });

    testWidgets('jumps to the new value with reduced motion', (tester) async {
      await tester.pumpWidget(
        _app(AnimatedMoneyText(Money.fromMajor(1)), reducedMotion: true),
      );
      await tester.pumpWidget(
        _app(AnimatedMoneyText(Money.fromMajor(900)), reducedMotion: true),
      );
      expect(find.textContaining('900'), findsOneWidget);
    });
  });

  testWidgets('the loading placeholder stands still with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const LoadingSkeleton()));
    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(find.byType(ShaderMask), findsOneWidget);

    await tester.pumpWidget(_app(const LoadingSkeleton(), reducedMotion: true));
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsNothing);
  });

  testWidgets('DayChangeBuilder rebuilds when resumed on another day', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 31, 23, 50);
    DateTime? previous;
    await tester.pumpWidget(
      _app(
        DayChangeBuilder(
          now: () => now,
          onDayChanged: (_, day) => previous = day,
          builder: (_, today) => Text('${today.year}-${today.day}'),
        ),
      ),
    );
    expect(find.text('2026-31'), findsOneWidget);

    void leaveAndReturn() {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    leaveAndReturn();
    expect(previous, isNull, reason: 'still the same day');

    now = DateTime(2027, 1, 1, 7);
    leaveAndReturn();
    await tester.pump();
    expect(find.text('2027-1'), findsOneWidget);
    expect(previous, DateTime(2026, 12, 31));
  });

  testWidgets('DayChangeBuilder rebuilds at midnight while the app is open', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 22, 23, 59);
    final changes = <DateTime>[];
    await tester.pumpWidget(
      _app(
        DayChangeBuilder(
          now: () => now,
          onDayChanged: (_, day) => changes.add(day),
          builder: (_, today) => Text('day ${today.day}'),
        ),
      ),
    );
    expect(find.text('day 22'), findsOneWidget);

    now = DateTime(2026, 12, 23, 0, 0, 1);
    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    expect(find.text('day 23'), findsOneWidget);

    // And again the next night.
    now = DateTime(2026, 12, 24, 0, 0, 1);
    await tester.pump(const Duration(days: 1));
    await tester.pump();
    expect(find.text('day 24'), findsOneWidget);
    expect(changes, [DateTime(2026, 12, 22), DateTime(2026, 12, 23)]);
  });

  testWidgets('icon and colour choices are named for screen readers', (
    tester,
  ) async {
    int? picked;
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            IconOptionPicker(
              options: const {'savings': Icons.savings_outlined},
              selected: 'savings',
              onChanged: (_) {},
            ),
            ColorOptionPicker(
              selected: 0xFF2A9D8F,
              onChanged: (value) => picked = value,
            ),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Piggy bank'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Red'));
    expect(picked, 0xFFC62828);
  });

  test('something due today is not overdue', () {
    final now = DateTime(2026, 12, 20, 18);
    expect(isBeforeToday(DateTime(2026, 12, 20), now: now), isFalse);
    expect(isBeforeToday(DateTime(2026, 12, 19, 23, 59), now: now), isTrue);
  });
}

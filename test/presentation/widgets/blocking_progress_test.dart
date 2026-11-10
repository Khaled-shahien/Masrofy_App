import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/presentation/widgets/blocking_progress.dart';

void main() {
  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            captured = context;
            return const Scaffold(body: Text('host'));
          },
        ),
      ),
    );
    return captured;
  }

  testWidgets('shows a modal dialog while the task runs', (tester) async {
    final context = await pumpHost(tester);
    final completer = Completer<int>();

    final result = runWithBlockingProgress(
      context,
      label: 'Working',
      task: () => completer.future,
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('blocking-progress-dialog')), findsOne);

    // The barrier is not dismissible.
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(find.byKey(const ValueKey('blocking-progress-dialog')), findsOne);

    completer.complete(42);
    expect(await result, 42);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('blocking-progress-dialog')),
      findsNothing,
    );
  });

  testWidgets('closes the dialog and rethrows when the task fails', (
    tester,
  ) async {
    final context = await pumpHost(tester);

    final result = runWithBlockingProgress<void>(
      context,
      label: 'Working',
      task: () async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        throw StateError('boom');
      },
    );
    await tester.pump();
    final expectation = expectLater(result, throwsStateError);
    await tester.pump(const Duration(milliseconds: 20));
    await expectation;
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('blocking-progress-dialog')),
      findsNothing,
    );
    expect(find.text('host'), findsOneWidget);
  });
}

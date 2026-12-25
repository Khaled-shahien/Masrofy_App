import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/app/masrofy_app.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_cubit.dart';
import 'package:masrofy/presentation/widgets/empty_state.dart';
import 'package:masrofy/presentation/widgets/transactions/add_transaction_sheet.dart';
import 'package:masrofy/presentation/widgets/transactions/transaction_formatters.dart';
import 'support/accounts_test_support.dart';

void main() {
  setUp(() async {
    serviceLocator.registerSingleton<SecureValueStore>(
      InMemorySecureValueStore(),
    );
    serviceLocator.registerSingleton<BiometricAuthenticationService>(
      InMemoryBiometricAuthenticationService(),
    );
    final settingsStore = InMemoryAppSettingsStore();
    await settingsStore.migrateOnboardingState(existingInstallation: true);
    serviceLocator.registerSingleton<AppSettingsStore>(settingsStore);
    await configureDependencies(
      existingInstallation: true,
      allowInMemoryStores: true,
    );
  });

  tearDown(serviceLocator.reset);

  testWidgets('shows the Arabic dashboard shell', (tester) async {
    await _pumpApp(tester);

    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.account_balance_wallet_outlined), findsWidgets);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
  });

  testWidgets('adds a daily expense from the floating action button', (
    tester,
  ) async {
    await _pumpApp(tester);

    await _addExpense(tester, '100');

    expect(find.byIcon(Icons.account_balance_wallet_outlined), findsWidgets);
  });

  testWidgets('groups same-day history entries under one date heading', (
    tester,
  ) async {
    await _pumpApp(tester);

    await _addExpense(tester, '100');
    await _addExpense(tester, '60');

    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();

    expect(find.text(formatDay(DateTime.now())), findsOneWidget);
  });

  testWidgets('saves amounts typed with Arabic digits and separators', (
    tester,
  ) async {
    await _pumpApp(tester);

    // "1,500.5" typed on an Arabic keyboard.
    await _addExpense(tester, '١٬٥٠٠٫٥');

    final saved = await serviceLocator<TransactionRepository>()
        .getTransactions();
    expect(saved.single.amount, const Money.minor(150050));
  });

  testWidgets('never reads a comma as a decimal point', (tester) async {
    await _pumpApp(tester);

    await _addExpense(tester, '1,500');

    final saved = await serviceLocator<TransactionRepository>()
        .getTransactions();
    expect(saved.single.amount, Money.fromMajor(1500));
  });

  testWidgets('editing keeps the exact fractional amount', (tester) async {
    final cubit = serviceLocator<TransactionsCubit>()..load();
    addTearDown(cubit.close);
    final transaction = FinancialTransaction(
      id: 'tx-edit',
      type: TransactionType.expense,
      amount: const Money.minor(1250),
      categoryId: 'expense_food_drink',
      date: DateTime(2019, 3, 4),
      createdAt: DateTime(2019, 3, 4),
      updatedAt: DateTime(2019, 3, 4),
    );

    await tester.pumpWidget(
      withTestAccounts(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: AddTransactionSheet(initialTransaction: transaction),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('transaction_amount_field')),
        matching: find.byType(TextField),
      ),
    );
    expect(field.controller!.text, '12.5');

    // A pre-2020 date must not break the date picker (AUDIT M-15).
    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(430, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const MasrofyApp());
  await tester.pumpAndSettle();
}

Future<void> _addExpense(WidgetTester tester, String amount) async {
  final emptyStateAction = find.descendant(
    of: find.byType(EmptyState),
    matching: find.byType(FilledButton),
  );
  if (tester.any(emptyStateAction)) {
    await tester.tap(emptyStateAction.first);
  } else {
    await tester.tap(find.byIcon(Icons.add));
  }
  await tester.pumpAndSettle();

  await tester.enterText(
    find.byKey(const ValueKey('transaction_amount_field')).last,
    amount,
  );

  // Any category, picked from the full list.
  final showAll = find.byKey(const ValueKey('category-show-all'));
  await tester.ensureVisible(showAll);
  await tester.tap(showAll);
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byKey(const ValueKey('category-picker-sheet')),
      matching: find.byKey(const ValueKey('category-tile-expense_other')),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('category-picker-sheet')), findsNothing);

  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  final saveButton = find.byKey(const ValueKey('save_transaction_button'));
  await tester.ensureVisible(saveButton);
  await tester.pumpAndSettle();
  tester.widget<FilledButton>(saveButton.last).onPressed?.call();
  await tester.pumpAndSettle();
}

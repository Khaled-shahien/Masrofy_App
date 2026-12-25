import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/app/masrofy_app.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';

/// Registers in-memory services for the whole app, past the first-run pages
/// and in English. Pair with `tearDown(serviceLocator.reset)`.
Future<void> setUpInMemoryApp() async {
  final settings = InMemoryAppSettingsStore();
  await settings.migrateOnboardingState(existingInstallation: true);
  await settings.saveLocaleCode('en');
  serviceLocator
    ..registerSingleton<SecureValueStore>(InMemorySecureValueStore())
    ..registerSingleton<BiometricAuthenticationService>(
      InMemoryBiometricAuthenticationService(),
    )
    ..registerSingleton<AppSettingsStore>(settings);
  await configureDependencies(
    existingInstallation: true,
    allowInMemoryStores: true,
  );
}

/// Pumps the app on a tall phone, so that Home needs little scrolling.
Future<void> pumpInMemoryApp(
  WidgetTester tester, {
  Size size = const Size(430, 1600),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MasrofyApp());
  await tester.pumpAndSettle();
}

FinancialTransaction testExpense(
  String id,
  num amount,
  DateTime date, {
  String categoryId = 'expense_food_drink',
  String? note,
  String? splitGroupId,
}) => FinancialTransaction(
  id: id,
  type: TransactionType.expense,
  amount: Money.fromMajor(amount),
  categoryId: categoryId,
  date: date,
  note: note,
  splitGroupId: splitGroupId,
  createdAt: date,
  updatedAt: date,
);

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/usecases/accounts/account_usecases.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/cubits/accounts/accounts_cubit.dart';

final _created = DateTime(2026);

/// The three accounts that replace the schema ≤ 4 wallets.
final legacyTestAccounts = <Account>[
  Account(
    id: LegacyAccountIds.cash,
    name: 'الكاش',
    kind: AccountKind.cash,
    openingBalance: Money.zero,
    colorValue: 0xFF2A9D8F,
    iconKey: 'payments',
    createdAt: _created,
    updatedAt: _created,
  ),
  Account(
    id: LegacyAccountIds.instaPay,
    name: 'إنستاباي',
    kind: AccountKind.bank,
    openingBalance: Money.zero,
    colorValue: 0xFF5E35B1,
    iconKey: 'bolt',
    sortOrder: 1,
    createdAt: _created,
    updatedAt: _created,
  ),
  Account(
    id: LegacyAccountIds.vodafoneCash,
    name: 'فودافون كاش',
    kind: AccountKind.mobileWallet,
    openingBalance: Money.zero,
    colorValue: 0xFFC62828,
    iconKey: 'phone_android',
    sortOrder: 2,
    createdAt: _created,
    updatedAt: _created,
  ),
];

/// [legacyTestAccounts] with English names.
final englishTestAccounts = <Account>[
  for (final (account, name) in [
    (legacyTestAccounts[0], 'Cash'),
    (legacyTestAccounts[1], 'InstaPay'),
    (legacyTestAccounts[2], 'Vodafone Cash'),
  ])
    account.copyWith(name: name),
];

/// An [AccountsCubit] over in-memory stores, already loading.
AccountsCubit testAccountsCubit({
  List<Account>? accounts,
  List<AccountMovement> movements = const [],
  List<Debt> debts = const [],
  Stream<List<FinancialTransaction>> Function()? watchTransactions,
}) {
  final accountStore = InMemoryRecordStore<Account>(
    (a) => a.id,
    accounts ?? legacyTestAccounts,
  );
  final movementStore = InMemoryRecordStore<AccountMovement>(
    (m) => m.id,
    movements,
  );
  final debtStore = InMemoryRecordStore<Debt>((d) => d.id, debts);
  var counter = 0;
  return AccountsCubit(
    accounts: accountStore,
    movements: movementStore,
    debts: debtStore,
    watchTransactions:
        watchTransactions ??
        () => Stream<List<FinancialTransaction>>.value(const []),
    service: AccountService(
      accounts: accountStore,
      movements: movementStore,
      transactions: () async => const [],
      debts: debtStore.getAll,
      generateId: () => 'id-${counter++}',
    ),
  )..load();
}

/// Provides a test [AccountsCubit] above [child].
Widget withTestAccounts(Widget child, {AccountsCubit? cubit}) {
  return BlocProvider<AccountsCubit>(
    create: (_) => cubit ?? testAccountsCubit(),
    child: child,
  );
}

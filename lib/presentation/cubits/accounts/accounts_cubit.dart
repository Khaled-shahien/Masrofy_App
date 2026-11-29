import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/account_movement.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/repositories/record_store.dart';
import '../../../domain/usecases/accounts/account_balances.dart';
import '../../../domain/usecases/accounts/account_usecases.dart';
import '../../../domain/value_objects/money.dart';

enum AccountsStatus { loading, ready, failure }

/// Why the last account operation failed; mapped to localized text.
enum AccountsFailure {
  load,
  save,
  invalidName,
  invalidAmount,
  sameAccount,
  unknownAccount,
  archivedAccount,
  accountInUse,
}

class AccountsState extends Equatable {
  const AccountsState({
    this.status = AccountsStatus.loading,
    this.overview = AccountsOverview.empty,
    this.movements = const [],
    this.debts = const [],
    this.failure,
  });

  final AccountsStatus status;
  final AccountsOverview overview;
  final List<AccountMovement> movements;

  /// Debts, for showing debt entries in account activity.
  final List<Debt> debts;
  final AccountsFailure? failure;

  List<Account> get activeAccounts => [
    for (final balance in overview.active) balance.account,
  ];

  Account? accountById(String? id) =>
      id == null ? null : overview.byId(id)?.account;

  AccountsState copyWith({
    AccountsStatus? status,
    AccountsOverview? overview,
    List<AccountMovement>? movements,
    List<Debt>? debts,
    AccountsFailure? failure,
    bool clearFailure = false,
  }) {
    return AccountsState(
      status: status ?? this.status,
      overview: overview ?? this.overview,
      movements: movements ?? this.movements,
      debts: debts ?? this.debts,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }

  @override
  List<Object?> get props => [status, overview, movements, debts, failure];
}

/// App-wide account balances and account operations.
class AccountsCubit extends Cubit<AccountsState> {
  AccountsCubit({
    required RecordStore<Account> accounts,
    required RecordStore<AccountMovement> movements,
    required RecordStore<Debt> debts,
    required Stream<List<FinancialTransaction>> Function() watchTransactions,
    required AccountService service,
  }) : _accounts = accounts,
       _movements = movements,
       _debts = debts,
       _watchTransactions = watchTransactions,
       _service = service,
       super(const AccountsState());

  final RecordStore<Account> _accounts;
  final RecordStore<AccountMovement> _movements;
  final RecordStore<Debt> _debts;
  final Stream<List<FinancialTransaction>> Function() _watchTransactions;
  final AccountService _service;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  List<Account>? _accountList;
  List<AccountMovement>? _movementList;
  List<Debt>? _debtList;
  List<FinancialTransaction>? _transactionList;

  void load() {
    if (_subscriptions.isNotEmpty) {
      return;
    }
    void onError(Object error, StackTrace stackTrace) {
      AppLogger.instance.error('accounts', error, stackTrace: stackTrace);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: AccountsStatus.failure,
            failure: AccountsFailure.load,
          ),
        );
      }
    }

    _subscriptions
      ..add(
        _accounts.watchAll().listen((value) {
          _accountList = value;
          _recompute();
        }, onError: onError),
      )
      ..add(
        _movements.watchAll().listen((value) {
          _movementList = value;
          _recompute();
        }, onError: onError),
      )
      ..add(
        _debts.watchAll().listen((value) {
          _debtList = value;
          _recompute();
        }, onError: onError),
      )
      ..add(
        _watchTransactions().listen((value) {
          _transactionList = value;
          _recompute();
        }, onError: onError),
      );
  }

  /// Retries after a load failure.
  Future<void> retry() async {
    await _cancelSubscriptions();
    emit(const AccountsState());
    load();
  }

  void _recompute() {
    final accounts = _accountList;
    final movements = _movementList;
    final debts = _debtList;
    final transactions = _transactionList;
    if (accounts == null ||
        movements == null ||
        debts == null ||
        transactions == null ||
        isClosed) {
      return;
    }
    final sortedMovements = movements.toList()
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
      });
    emit(
      state.copyWith(
        status: AccountsStatus.ready,
        overview: buildAccountsOverview(
          accounts: accounts,
          transactions: transactions,
          movements: movements,
          debts: debts,
        ),
        movements: List.unmodifiable(sortedMovements),
        debts: debts,
      ),
    );
  }

  Future<Account?> saveAccount({
    required String name,
    required AccountKind kind,
    required Money openingBalance,
    required int colorValue,
    required String iconKey,
    String? id,
    String? presetId,
    Money? creditLimit,
    bool includeInTotal = true,
    String? note,
  }) {
    return _run(
      () => _service.saveAccount(
        id: id,
        name: name,
        kind: kind,
        openingBalance: openingBalance,
        colorValue: colorValue,
        iconKey: iconKey,
        presetId: presetId,
        creditLimit: creditLimit,
        includeInTotal: includeInTotal,
        note: note,
      ),
    );
  }

  Future<bool> setArchived(String id, {required bool archived}) async =>
      await _run(() async {
        await _service.setArchived(id, archived: archived);
        return true;
      }) ??
      false;

  Future<bool> deleteAccount(String id) async =>
      await _run(() async {
        await _service.deleteAccount(id);
        return true;
      }) ??
      false;

  Future<bool> transfer({
    required String fromAccountId,
    required String toAccountId,
    required Money amount,
    required DateTime date,
    String? note,
    String? id,
  }) async =>
      await _run(() async {
        await _service.recordTransfer(
          id: id,
          fromAccountId: fromAccountId,
          toAccountId: toAccountId,
          amount: amount,
          date: date,
          note: note,
        );
        return true;
      }) ??
      false;

  /// Returns `true` when an adjustment was recorded, `false` when the
  /// balance already matched, `null` on failure.
  Future<bool?> reconcile({
    required String accountId,
    required Money actualBalance,
    String? reason,
    DateTime? date,
  }) {
    final current = state.overview.byId(accountId)?.balance ?? Money.zero;
    return _run(
      () => _service.reconcile(
        accountId: accountId,
        currentBalance: current,
        actualBalance: actualBalance,
        date: date ?? DateTime.now(),
        reason: reason,
      ),
    );
  }

  /// Deletes a movement and returns it for Undo.
  Future<AccountMovement?> deleteMovement(String id) async {
    final matches = state.movements.where((m) => m.id == id);
    final removed = matches.isEmpty ? null : matches.first;
    final ok = await _run(() async {
      await _service.deleteMovement(id);
      return true;
    });
    return ok == true ? removed : null;
  }

  Future<void> restoreMovement(AccountMovement movement) async {
    await _run(() async {
      await _service.restoreMovement(movement);
      return true;
    });
  }

  void clearFailure() {
    if (state.failure != null) {
      emit(state.copyWith(clearFailure: true));
    }
  }

  Future<T?> _run<T>(Future<T> Function() action) async {
    emit(state.copyWith(clearFailure: true));
    try {
      return await action();
    } on AccountValidationException catch (error) {
      emit(state.copyWith(failure: _failureFor(error.reason)));
      return null;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'accounts',
        error,
        stackTrace: stackTrace,
        context: 'write failed',
      );
      emit(state.copyWith(failure: AccountsFailure.save));
      return null;
    }
  }

  AccountsFailure _failureFor(AccountFailureReason reason) {
    return switch (reason) {
      AccountFailureReason.invalidName => AccountsFailure.invalidName,
      AccountFailureReason.invalidAmount => AccountsFailure.invalidAmount,
      AccountFailureReason.sameAccount => AccountsFailure.sameAccount,
      AccountFailureReason.unknownAccount => AccountsFailure.unknownAccount,
      AccountFailureReason.archivedAccount => AccountsFailure.archivedAccount,
      AccountFailureReason.accountInUse => AccountsFailure.accountInUse,
    };
  }

  Future<void> _cancelSubscriptions() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    return super.close();
  }
}

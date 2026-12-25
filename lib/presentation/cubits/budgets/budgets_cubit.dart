import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../domain/entities/budget.dart';
import '../../../domain/entities/budget_period.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/budgets/budget_usecase_exception.dart';
import '../../../domain/usecases/budgets/calculate_budget_progress.dart';
import '../../../domain/usecases/budgets/delete_budget.dart';
import '../../../domain/usecases/budgets/save_budget.dart';
import '../../../domain/usecases/budgets/watch_budgets.dart';
import '../../../domain/usecases/categories/watch_categories.dart';
import '../../../domain/usecases/transactions/watch_transactions.dart';
import '../../../domain/value_objects/money.dart';
import 'budgets_state.dart';

class BudgetsCubit extends Cubit<BudgetsState> {
  BudgetsCubit({
    required this._watchBudgets,
    required WatchTransactions watchTransactions,
    required this._watchCategories,
    required this._saveBudget,
    required this._deleteBudget,
    required this._calculateBudgetProgress,
    DateTime Function()? now,
    int Function()? firstWeekday,
  }) : _watchTransactions = watchTransactions,
       _now = now ?? DateTime.now,
       _firstWeekday = firstWeekday ?? (() => DateTime.monday),
       super(BudgetsState(selectedPeriod: _initialPeriod(now)));

  final DateTime Function() _now;
  final int Function() _firstWeekday;

  /// First day of the week for weekly budgets (DECISIONS D-011).
  int get firstWeekday => _firstWeekday();

  /// The day whose week weekly budgets show: today in the current month,
  /// otherwise the nearest day of the month being viewed.
  DateTime get referenceDay {
    final today = _now();
    final period = state.selectedPeriod;
    if (period.contains(today)) {
      return DateTime(today.year, today.month, today.day);
    }
    return today.isBefore(period.start)
        ? period.start
        : DateTime(
            period.endExclusive.year,
            period.endExclusive.month,
            period.endExclusive.day - 1,
          );
  }

  final WatchBudgets _watchBudgets;
  final WatchTransactions _watchTransactions;
  final WatchCategories _watchCategories;
  final SaveBudget _saveBudget;
  final DeleteBudget _deleteBudget;
  final CalculateBudgetProgress _calculateBudgetProgress;

  StreamSubscription<List<Budget>>? _budgetsSubscription;
  StreamSubscription<List<FinancialTransaction>>? _transactionsSubscription;
  StreamSubscription<List<Category>>? _categoriesSubscription;

  var _budgetsReady = false;
  var _transactionsReady = false;
  var _categoriesReady = false;

  void load() {
    emit(state.copyWith(status: BudgetsStatus.loading, clearFailure: true));
    _budgetsReady = false;
    _transactionsReady = false;
    _categoriesReady = false;
    unawaited(_transactionsSubscription?.cancel());
    unawaited(_categoriesSubscription?.cancel());
    _watchSelectedPeriod();
    _transactionsSubscription = _watchTransactions().listen(
      (transactions) {
        _transactionsReady = true;
        emit(state.copyWith(transactions: transactions, clearFailure: true));
        _emitCalculatedState();
      },
      onError: _emitStorageFailure,
    );
    _categoriesSubscription =
        _watchCategories(
          type: TransactionType.expense,
          includeHidden: true,
        ).listen(
          (categories) {
            _categoriesReady = true;
            emit(state.copyWith(categories: categories, clearFailure: true));
            _emitCalculatedState();
          },
          onError: _emitStorageFailure,
        );
  }

  void previousMonth() {
    _selectPeriod(state.selectedPeriod.previous);
  }

  void nextMonth() {
    _selectPeriod(state.selectedPeriod.next);
  }

  Future<bool> save({
    required String categoryId,
    required Money amount,
    String? id,
    String? note,
    BudgetCadence cadence = BudgetCadence.monthly,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(state.copyWith(isSaving: true, clearFailure: true));
    try {
      await _saveBudget(
        SaveBudgetInput(
          id: id,
          categoryId: categoryId,
          amount: amount,
          period: state.selectedPeriod,
          note: note,
          cadence: cadence,
          startDate: startDate,
          endDate: endDate,
        ),
      );
      emit(state.copyWith(isSaving: false, clearFailure: true));
      return true;
    } on DuplicateBudgetException {
      emit(
        state.copyWith(
          isSaving: false,
          failure: BudgetsFailure.duplicate,
        ),
      );
      return false;
    } on InvalidBudgetException {
      emit(
        state.copyWith(
          isSaving: false,
          failure: BudgetsFailure.validation,
        ),
      );
      return false;
    } on BudgetCategoryException {
      emit(
        state.copyWith(
          isSaving: false,
          failure: BudgetsFailure.invalidCategory,
        ),
      );
      return false;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('budgets', error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          isSaving: false,
          failure: BudgetsFailure.storage,
        ),
      );
      return false;
    }
  }

  /// Deletes a budget and returns it for Undo; `null` when it failed.
  Future<Budget?> delete(String id) async {
    Budget? removed;
    for (final budget in state.budgets) {
      if (budget.id == id) {
        removed = budget;
      }
    }
    emit(state.copyWith(isSaving: true, clearFailure: true));
    try {
      await _deleteBudget(id);
      emit(state.copyWith(isSaving: false, clearFailure: true));
      return removed;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('budgets', error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          isSaving: false,
          failure: BudgetsFailure.storage,
        ),
      );
      return null;
    }
  }

  /// Puts back a budget returned by [delete].
  Future<bool> restore(Budget budget) async {
    try {
      await _saveBudget(
        SaveBudgetInput(
          id: budget.id,
          categoryId: budget.categoryId,
          amount: budget.amount,
          period: budget.period,
          note: budget.note,
          cadence: budget.cadence,
          startDate: budget.startDate,
          endDate: budget.endDate,
        ),
      );
      return true;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('budgets', error, stackTrace: stackTrace);
      return false;
    }
  }

  /// Copies the previous month's monthly budgets into the selected month,
  /// skipping categories that already have one or can no longer take one.
  /// Returns how many were copied.
  Future<int> copyPreviousMonth() async {
    final target = state.selectedPeriod;
    emit(state.copyWith(isSaving: true, clearFailure: true));
    var copied = 0;
    try {
      for (final budget in await _previousMonthly(target)) {
        try {
          await _saveBudget(
            SaveBudgetInput(
              categoryId: budget.categoryId,
              amount: budget.amount,
              period: target,
              note: budget.note,
            ),
          );
          copied++;
        } on DuplicateBudgetException {
          continue;
        } on BudgetCategoryException {
          continue;
        }
      }
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('budgets', error, stackTrace: stackTrace);
    }
    if (!isClosed) {
      emit(state.copyWith(isSaving: false));
    }
    return copied;
  }

  Future<List<Budget>> _previousMonthly(BudgetPeriod period) async => [
    for (final budget in await _watchBudgets(period: period.previous).first)
      if (budget.cadence == BudgetCadence.monthly) budget,
  ];

  Future<void> _refreshCopyable() async {
    final period = state.selectedPeriod;
    final hasOwn = state.budgets.any(
      (budget) => budget.cadence == BudgetCadence.monthly,
    );
    var count = 0;
    if (!hasOwn) {
      try {
        count = (await _previousMonthly(period)).length;
      } on Object catch (error, stackTrace) {
        AppLogger.instance.error('budgets', error, stackTrace: stackTrace);
      }
    }
    if (!isClosed && state.selectedPeriod == period) {
      emit(state.copyWith(copyableBudgets: count));
    }
  }

  /// Moves on to the new day: a new month when the current one was shown.
  void refreshDay({required DateTime previousDay}) {
    final current = BudgetPeriod.fromDate(_now());
    if (state.selectedPeriod == BudgetPeriod.fromDate(previousDay) &&
        state.selectedPeriod != current) {
      _selectPeriod(current);
    } else {
      _emitCalculatedState();
    }
  }

  void retry() {
    load();
  }

  void _selectPeriod(BudgetPeriod period) {
    if (period == state.selectedPeriod) {
      return;
    }
    _budgetsReady = false;
    emit(
      state.copyWith(
        selectedPeriod: period,
        status: BudgetsStatus.loading,
        budgets: const [],
        progress: const [],
        copyableBudgets: 0,
        clearFailure: true,
      ),
    );
    _watchSelectedPeriod();
  }

  void _watchSelectedPeriod() {
    unawaited(_budgetsSubscription?.cancel());
    _budgetsSubscription = _watchBudgets(period: state.selectedPeriod).listen(
      (budgets) {
        _budgetsReady = true;
        emit(state.copyWith(budgets: budgets, clearFailure: true));
        _emitCalculatedState();
        unawaited(_refreshCopyable());
      },
      onError: _emitStorageFailure,
    );
  }

  void _emitCalculatedState() {
    if (!_budgetsReady || !_transactionsReady || !_categoriesReady) {
      return;
    }

    final progress = _calculateBudgetProgress(
      budgets: state.budgets,
      transactions: state.transactions,
      reference: referenceDay,
      firstWeekday: _firstWeekday(),
    );
    // Monthly first, then weekly, then custom; stable within each.
    final ordered = [
      for (final cadence in BudgetCadence.values)
        ...progress.where((item) => item.budget.cadence == cadence),
    ];
    emit(
      state.copyWith(
        status: ordered.isEmpty ? BudgetsStatus.empty : BudgetsStatus.loaded,
        progress: ordered,
        clearFailure: true,
      ),
    );
  }

  void _emitStorageFailure(Object error, StackTrace stackTrace) {
    AppLogger.instance.error('budgets', error, stackTrace: stackTrace);
    emit(
      state.copyWith(
        status: BudgetsStatus.failure,
        failure: BudgetsFailure.storage,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _budgetsSubscription?.cancel();
    await _transactionsSubscription?.cancel();
    await _categoriesSubscription?.cancel();
    return super.close();
  }
}

BudgetPeriod _initialPeriod(DateTime Function()? now) {
  final value = now?.call() ?? DateTime.now();
  return BudgetPeriod.fromDate(value);
}

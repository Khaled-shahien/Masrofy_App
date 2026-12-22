import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_filter.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/categories/watch_categories.dart';
import '../../../domain/usecases/transactions/delete_transaction.dart';
import '../../../domain/usecases/transactions/restore_transaction.dart';
import '../../../domain/usecases/transactions/save_split_transaction.dart';
import '../../../domain/usecases/transactions/save_transaction.dart';
import '../../../domain/usecases/transactions/watch_transactions.dart';
import '../../../domain/value_objects/money.dart';
import 'transactions_state.dart';

class TransactionsCubit extends Cubit<TransactionsState> {
  TransactionsCubit({
    required this._watchTransactions,
    required WatchCategories watchCategories,
    required this._saveTransaction,
    required this._deleteTransaction,
    required this._restoreTransaction,
    this._saveSplit,
  }) : _watchCategories = watchCategories,
       super(const TransactionsState());

  final WatchTransactions _watchTransactions;
  final WatchCategories _watchCategories;
  final SaveTransaction _saveTransaction;
  final DeleteTransaction _deleteTransaction;
  final RestoreTransaction _restoreTransaction;
  final SaveSplitTransaction? _saveSplit;

  StreamSubscription<List<FinancialTransaction>>? _transactionsSubscription;
  StreamSubscription<List<Category>>? _categoriesSubscription;
  Timer? _searchDebounce;
  Map<String, String> _searchLabels = const {};

  // The two streams answer separately. Until both have, the list is not
  // "ready": the empty state flashed at every start otherwise.
  bool _transactionsLoaded = false;
  bool _categoriesLoaded = false;

  void load() {
    emit(
      state.copyWith(status: TransactionsStatus.loading, clearFailure: true),
    );
    unawaited(_transactionsSubscription?.cancel());
    unawaited(_categoriesSubscription?.cancel());
    _transactionsLoaded = false;
    _categoriesLoaded = false;

    _transactionsSubscription = _watchTransactions().listen(
      (transactions) => _emitData(transactions: transactions),
      onError: (Object error, StackTrace stackTrace) =>
          _loadFailed(error, stackTrace, 'watch transactions'),
    );

    _categoriesSubscription = _watchCategories(includeHidden: true).listen(
      (categories) => _emitData(categories: categories),
      onError: (Object error, StackTrace stackTrace) =>
          _loadFailed(error, stackTrace, 'watch categories'),
    );
  }

  Future<bool> save(SaveTransactionInput input) async {
    emit(state.copyWith(isSaving: true, clearFailure: true));
    try {
      await _saveTransaction(input);
      emit(state.copyWith(isSaving: false, clearFailure: true));
      return true;
    } on TransactionValidationException catch (error) {
      emit(
        state.copyWith(
          isSaving: false,
          failure: switch (error.reason) {
            TransactionValidationFailureReason.invalidAmount =>
              TransactionsFailure.invalidAmount,
            TransactionValidationFailureReason.missingCategory =>
              TransactionsFailure.missingCategory,
            TransactionValidationFailureReason.unknownCategory =>
              TransactionsFailure.unknownCategory,
            TransactionValidationFailureReason.categoryTypeMismatch ||
            TransactionValidationFailureReason.refundNotExpense =>
              TransactionsFailure.categoryTypeMismatch,
            TransactionValidationFailureReason.unknownAccount =>
              TransactionsFailure.unknownAccount,
          },
        ),
      );
      return false;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'transactions',
        error,
        stackTrace: stackTrace,
        context: 'save failed',
      );
      emit(state.copyWith(isSaving: false, failure: TransactionsFailure.save));
      return false;
    }
  }

  /// Deletes [id] and returns the removed transaction so the UI can offer
  /// Undo; returns `null` if it failed (the failure is in the state).
  Future<FinancialTransaction?> delete(String id) async {
    final deleted = state.transactions.where((item) => item.id == id);
    try {
      await _deleteTransaction(id);
      return deleted.isEmpty ? null : deleted.first;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'transactions',
        error,
        stackTrace: stackTrace,
        context: 'delete failed',
      );
      emit(state.copyWith(failure: TransactionsFailure.delete));
      return null;
    }
  }

  /// Deletes [id] and, for a split purchase, every other part with it.
  /// Returns what was deleted (for undo), or an empty list on failure.
  Future<List<FinancialTransaction>> deleteWithParts(String id) async {
    final target = state.transactions.where((item) => item.id == id);
    if (target.isEmpty) {
      return const [];
    }
    final group = target.first.splitGroupId;
    final parts = group == null
        ? [target.first]
        : [
            for (final item in state.transactions)
              if (item.splitGroupId == group) item,
          ];
    final deleted = <FinancialTransaction>[];
    try {
      for (final part in parts) {
        await _deleteTransaction(part.id);
        deleted.add(part);
      }
      return parts;
    } on Object catch (error, stackTrace) {
      // All or nothing: half a purchase would silently change the totals.
      await undoDeleteAll(deleted);
      AppLogger.instance.error(
        'transactions',
        error,
        stackTrace: stackTrace,
        context: 'delete failed',
      );
      emit(state.copyWith(failure: TransactionsFailure.delete));
      return const [];
    }
  }

  /// Restores everything returned by [deleteWithParts].
  Future<void> undoDeleteAll(List<FinancialTransaction> transactions) async {
    for (final transaction in transactions) {
      await undoDelete(transaction);
    }
  }

  /// Saves a purchase split across categories; `false` on a validation or
  /// storage failure (shown through [TransactionsState.failure]).
  Future<bool> saveSplit(SaveSplitInput input) async {
    final saveSplit = _saveSplit;
    if (saveSplit == null) {
      return false;
    }
    emit(state.copyWith(isSaving: true, clearFailure: true));
    try {
      await saveSplit(input);
      emit(state.copyWith(isSaving: false, clearFailure: true));
      return true;
    } on TransactionValidationException catch (error) {
      emit(
        state.copyWith(
          isSaving: false,
          failure: switch (error.reason) {
            TransactionValidationFailureReason.unknownAccount =>
              TransactionsFailure.unknownAccount,
            TransactionValidationFailureReason.unknownCategory =>
              TransactionsFailure.unknownCategory,
            TransactionValidationFailureReason.missingCategory =>
              TransactionsFailure.missingCategory,
            TransactionValidationFailureReason.categoryTypeMismatch ||
            TransactionValidationFailureReason.refundNotExpense =>
              TransactionsFailure.categoryTypeMismatch,
            TransactionValidationFailureReason.invalidAmount =>
              TransactionsFailure.invalidAmount,
          },
        ),
      );
      return false;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('transactions', error, stackTrace: stackTrace);
      emit(state.copyWith(isSaving: false, failure: TransactionsFailure.save));
      return false;
    }
  }

  /// Restores a transaction returned by [delete].
  Future<void> undoDelete(FinancialTransaction transaction) async {
    try {
      await _restoreTransaction(transaction);
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error(
        'transactions',
        error,
        stackTrace: stackTrace,
        context: 'undo delete failed',
      );
      emit(state.copyWith(failure: TransactionsFailure.save));
    }
  }

  void updateSearchQuery(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _setFilter(state.filter.copyWith(query: query));
    });
  }

  void setTypeFilter(TransactionType? type) {
    _setFilter(state.filter.copyWith(type: type, clearType: type == null));
  }

  void setCategoryFilter(String? categoryId) {
    _setFilter(
      state.filter.copyWith(
        categoryId: categoryId,
        clearCategory: categoryId == null,
      ),
    );
  }

  void setAccountFilter(String? accountId) {
    _setFilter(
      state.filter.copyWith(
        accountId: accountId,
        clearAccountId: accountId == null,
      ),
    );
  }

  void setDateRange({DateTime? startDate, DateTime? endDate}) {
    _setFilter(
      state.filter.copyWith(
        startDate: startDate,
        endDate: endDate,
        clearStartDate: startDate == null,
        clearEndDate: endDate == null,
      ),
    );
  }

  void setAmountRange({Money? minAmount, Money? maxAmount}) {
    _setFilter(
      state.filter.copyWith(
        minAmount: minAmount,
        maxAmount: maxAmount,
        clearMinAmount: minAmount == null,
        clearMaxAmount: maxAmount == null,
      ),
    );
  }

  void setHasPersonName(bool? value) {
    _setFilter(
      state.filter.copyWith(
        hasPersonName: value,
        clearHasPersonName: value == null,
      ),
    );
  }

  void setHasNote(bool? value) {
    _setFilter(
      state.filter.copyWith(hasNote: value, clearHasNote: value == null),
    );
  }

  /// Display names (localized categories, account names) used by search.
  /// Applied on the next filter change.
  void setSearchLabels(Map<String, String> labels) {
    _searchLabels = Map.unmodifiable(labels);
  }

  void clearFilters() {
    _searchDebounce?.cancel();
    _setFilter(const TransactionFilter());
  }

  /// Replaces every filter at once, e.g. when a report opens the
  /// transactions behind one of its figures.
  void applyFilter(TransactionFilter filter) => _setFilter(filter);

  void _setFilter(TransactionFilter filter) {
    emit(
      state.copyWith(
        filter: filter,
        filteredTransactions: _filterTransactions(
          state.transactions,
          state.categories,
          filter,
          _searchLabels,
        ),
        clearFailure: true,
      ),
    );
  }

  void _emitData({
    List<FinancialTransaction>? transactions,
    List<Category>? categories,
  }) {
    _transactionsLoaded = _transactionsLoaded || transactions != null;
    _categoriesLoaded = _categoriesLoaded || categories != null;
    final nextTransactions = transactions ?? state.transactions;
    final nextCategories = categories ?? state.categories;
    emit(
      state.copyWith(
        status: _transactionsLoaded && _categoriesLoaded
            ? TransactionsStatus.ready
            : state.status,
        transactions: nextTransactions,
        categories: nextCategories,
        filteredTransactions: _filterTransactions(
          nextTransactions,
          nextCategories,
          state.filter,
          _searchLabels,
        ),
        clearFailure: true,
      ),
    );
  }

  void _loadFailed(Object error, StackTrace stackTrace, String context) {
    AppLogger.instance.error(
      'transactions',
      error,
      stackTrace: stackTrace,
      context: context,
    );
    emit(
      state.copyWith(
        status: TransactionsStatus.failure,
        failure: TransactionsFailure.load,
      ),
    );
  }

  @override
  Future<void> close() async {
    _searchDebounce?.cancel();
    await _transactionsSubscription?.cancel();
    await _categoriesSubscription?.cancel();
    return super.close();
  }
}

List<FinancialTransaction> _filterTransactions(
  List<FinancialTransaction> transactions,
  List<Category> categories,
  TransactionFilter filter,
  Map<String, String> searchLabels,
) {
  final categoriesById = {
    for (final category in categories) category.id: category,
  };
  return transactions
      .where(
        (transaction) => filter.matches(
          transaction,
          category: categoriesById[transaction.categoryId],
          searchLabels: searchLabels,
        ),
      )
      .toList(growable: false);
}

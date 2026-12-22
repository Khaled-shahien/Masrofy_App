import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/recurring_payment.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/repositories/record_store.dart';
import '../../../domain/usecases/recurring/recurring_service.dart';
import '../../../domain/value_objects/money.dart';
import 'plan_failure.dart';

class BillsState extends Equatable {
  const BillsState({
    this.status = PlanStatus.loading,
    this.bills = const [],
    this.failure,
  });

  final PlanStatus status;

  /// Most urgent first.
  final List<BillView> bills;
  final PlanFailure? failure;

  List<BillView> get active =>
      bills.where((b) => b.isActive).toList(growable: false);

  List<BillView> get inactive =>
      bills.where((b) => !b.isActive).toList(growable: false);

  /// Overdue or due within [billDueSoonDays].
  List<BillView> get upcoming => active
      .where((b) => b.status != BillStatus.upcoming)
      .toList(growable: false);

  BillsState copyWith({
    PlanStatus? status,
    List<BillView>? bills,
    PlanFailure? failure,
    bool clearFailure = false,
  }) => BillsState(
    status: status ?? this.status,
    bills: bills ?? this.bills,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, bills, failure];
}

class BillsCubit extends Cubit<BillsState> {
  BillsCubit({
    required RecordStore<RecurringPayment> rules,
    required Stream<List<FinancialTransaction>> Function() watchTransactions,
    required RecurringService service,
    DateTime Function()? now,
  }) : _rules = rules,
       _watchTransactions = watchTransactions,
       _service = service,
       _now = now ?? DateTime.now,
       super(const BillsState());

  final RecordStore<RecurringPayment> _rules;
  final Stream<List<FinancialTransaction>> Function() _watchTransactions;
  final RecurringService _service;
  final DateTime Function() _now;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  List<RecurringPayment>? _ruleList;
  List<FinancialTransaction>? _transactionList;

  /// Starts or restarts watching; also the retry after a failed load.
  void load() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    _ruleList = null;
    _transactionList = null;
    if (state.status == PlanStatus.failure) {
      emit(state.copyWith(status: PlanStatus.loading, clearFailure: true));
    }
    void onError(Object error, StackTrace stackTrace) {
      AppLogger.instance.error('bills', error, stackTrace: stackTrace);
      emit(
        state.copyWith(status: PlanStatus.failure, failure: PlanFailure.load),
      );
    }

    _subscriptions
      ..add(
        _rules.watchAll().listen((rules) {
          _ruleList = rules;
          _recompute();
        }, onError: onError),
      )
      ..add(
        _watchTransactions().listen((transactions) {
          _transactionList = transactions;
          _recompute();
        }, onError: onError),
      );
  }

  /// Due dates count from today; call when the day changes.
  void refreshDay() => _recompute();

  void _recompute() {
    final rules = _ruleList;
    final transactions = _transactionList;
    if (rules == null || transactions == null || isClosed) {
      return;
    }
    emit(
      state.copyWith(
        status: PlanStatus.ready,
        bills: List.unmodifiable(
          buildBillViews(
            rules: rules,
            transactions: transactions,
            now: _now(),
          ),
        ),
      ),
    );
  }

  Future<bool> save({
    required String title,
    required TransactionType type,
    required Money amount,
    required String categoryId,
    required RecurrenceFrequency frequency,
    required DateTime startDate,
    String? id,
    int interval = 1,
    bool isVariableAmount = false,
    String? accountId,
    int? occurrenceLimit,
  }) async =>
      await _run(() async {
        await _service.saveRule(
          id: id,
          title: title,
          type: type,
          amount: amount,
          categoryId: categoryId,
          frequency: frequency,
          startDate: startDate,
          interval: interval,
          isVariableAmount: isVariableAmount,
          accountId: accountId,
          occurrenceLimit: occurrenceLimit,
        );
        return true;
      }) ??
      false;

  Future<bool> markPaid({
    required String ruleId,
    required DateTime dueDate,
    required Money amount,
    required DateTime paidOn,
    String? accountId,
  }) async =>
      await _run(() async {
        await _service.markPaid(
          ruleId: ruleId,
          dueDate: dueDate,
          amount: amount,
          paidOn: paidOn,
          accountId: accountId,
        );
        return true;
      }) ??
      false;

  Future<bool> skip(String ruleId, DateTime dueDate) async =>
      await _run(() async {
        await _service.skip(ruleId: ruleId, dueDate: dueDate);
        return true;
      }) ??
      false;

  Future<bool> setPaused(String ruleId, {required bool paused}) async =>
      await _run(() async {
        await _service.setPaused(ruleId, paused: paused);
        return true;
      }) ??
      false;

  Future<RecurringPayment?> delete(String ruleId) async {
    RecurringPayment? removed;
    for (final bill in state.bills) {
      if (bill.rule.id == ruleId) {
        removed = bill.rule;
      }
    }
    final ok = await _run(() async {
      await _service.deleteRule(ruleId);
      return true;
    });
    return ok == true ? removed : null;
  }

  Future<void> restore(RecurringPayment rule) =>
      _run(() => _service.restoreRule(rule));

  Future<T?> _run<T>(Future<T> Function() action) {
    emit(state.copyWith(clearFailure: true));
    return runPlanAction(
      'bills',
      action,
      (failure) => emit(state.copyWith(failure: failure)),
    );
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/repositories/record_store.dart';
import '../../../domain/usecases/debts/debt_service.dart';
import '../../../domain/value_objects/money.dart';
import 'plan_failure.dart';

class DebtsState extends Equatable {
  const DebtsState({
    this.status = PlanStatus.loading,
    this.debts = const [],
    this.failure,
  });

  final PlanStatus status;

  /// Open debts first (earliest due date first), then settled ones.
  final List<Debt> debts;
  final PlanFailure? failure;

  List<Debt> get open =>
      debts.where((d) => !d.isSettled).toList(growable: false);

  List<Debt> get settled =>
      debts.where((d) => d.isSettled).toList(growable: false);

  Money get owedToMe =>
      Money.sum(open.map((d) => d.net).where((net) => net.isPositive));

  Money get iOwe =>
      -Money.sum(open.map((d) => d.net).where((net) => net.isNegative));

  Debt? byId(String id) {
    for (final debt in debts) {
      if (debt.id == id) {
        return debt;
      }
    }
    return null;
  }

  DebtsState copyWith({
    PlanStatus? status,
    List<Debt>? debts,
    PlanFailure? failure,
    bool clearFailure = false,
  }) => DebtsState(
    status: status ?? this.status,
    debts: debts ?? this.debts,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, debts, failure];
}

class DebtsCubit extends Cubit<DebtsState> {
  DebtsCubit({required RecordStore<Debt> debts, required DebtService service})
    : _debts = debts,
      _service = service,
      super(const DebtsState());

  final RecordStore<Debt> _debts;
  final DebtService _service;
  StreamSubscription<List<Debt>>? _subscription;

  void load() {
    unawaited(_subscription?.cancel());
    _subscription = _debts.watchAll().listen(
      (debts) {
        final sorted = debts.toList()..sort(_compare);
        emit(
          state.copyWith(
            status: PlanStatus.ready,
            debts: List.unmodifiable(sorted),
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error('debts', error, stackTrace: stackTrace);
        emit(
          state.copyWith(status: PlanStatus.failure, failure: PlanFailure.load),
        );
      },
    );
  }

  static int _compare(Debt a, Debt b) {
    if (a.isSettled != b.isSettled) {
      return a.isSettled ? 1 : -1;
    }
    final aDue = a.dueDate;
    final bDue = b.dueDate;
    if (aDue != null && bDue != null) {
      return aDue.compareTo(bDue);
    }
    if (aDue != null || bDue != null) {
      return aDue != null ? -1 : 1;
    }
    return b.updatedAt.compareTo(a.updatedAt);
  }

  Future<bool> create({
    required String personName,
    required DebtDirection direction,
    required Money amount,
    required DateTime date,
    String? accountId,
    DateTime? dueDate,
    String? note,
  }) async =>
      await _run(() async {
        await _service.createDebt(
          personName: personName,
          direction: direction,
          amount: amount,
          date: date,
          accountId: accountId,
          dueDate: dueDate,
          note: note,
        );
        return true;
      }) ??
      false;

  Future<bool> updateDetails({
    required String debtId,
    required String personName,
    DateTime? dueDate,
    String? note,
  }) async =>
      await _run(() async {
        await _service.updateDetails(
          debtId: debtId,
          personName: personName,
          dueDate: dueDate,
          note: note,
        );
        return true;
      }) ??
      false;

  Future<bool> addEntry({
    required String debtId,
    required DebtEntryKind kind,
    required Money amount,
    required DateTime date,
    String? accountId,
    String? note,
  }) async =>
      await _run(() async {
        await _service.addEntry(
          debtId: debtId,
          kind: kind,
          amount: amount,
          date: date,
          accountId: accountId,
          note: note,
        );
        return true;
      }) ??
      false;

  Future<bool> createCircle({
    required String name,
    required MoneyCircle circle,
    required int turnsPaid,
    String? note,
  }) async =>
      await _run(() async {
        await _service.createCircle(
          name: name,
          circle: circle,
          turnsPaid: turnsPaid,
          note: note,
        );
        return true;
      }) ??
      false;

  Future<bool> updateCircle({
    required String debtId,
    required String name,
    required int myTurn,
    String? note,
  }) async =>
      await _run(() async {
        await _service.updateCircle(
          debtId: debtId,
          name: name,
          myTurn: myTurn,
          note: note,
        );
        return true;
      }) ??
      false;

  Future<bool> addCircleEntry({
    required String debtId,
    required DebtEntryKind kind,
    required DateTime date,
    String? accountId,
  }) async =>
      await _run(() async {
        await _service.addCircleEntry(
          debtId: debtId,
          kind: kind,
          date: date,
          accountId: accountId,
        );
        return true;
      }) ??
      false;

  Future<bool> deleteEntry(String debtId, String entryId) async =>
      await _run(() async {
        await _service.deleteEntry(debtId: debtId, entryId: entryId);
        return true;
      }) ??
      false;

  /// Deletes a debt and returns it for Undo.
  Future<Debt?> delete(String debtId) async {
    final debt = state.byId(debtId);
    final ok = await _run(() async {
      await _service.deleteDebt(debtId);
      return true;
    });
    return ok == true ? debt : null;
  }

  Future<void> restore(Debt debt) => _run(() => _service.restoreDebt(debt));

  Future<T?> _run<T>(Future<T> Function() action) {
    emit(state.copyWith(clearFailure: true));
    return runPlanAction(
      'debts',
      action,
      (failure) => emit(state.copyWith(failure: failure)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

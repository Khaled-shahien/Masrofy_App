import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../domain/entities/savings_goal.dart';
import '../../../domain/repositories/record_store.dart';
import '../../../domain/usecases/goals/goal_service.dart';
import '../../../domain/value_objects/money.dart';
import 'plan_failure.dart';

class GoalsState extends Equatable {
  const GoalsState({
    this.status = PlanStatus.loading,
    this.goals = const [],
    this.failure,
  });

  final PlanStatus status;
  final List<SavingsGoal> goals;
  final PlanFailure? failure;

  List<SavingsGoal> get active =>
      goals.where((g) => !g.isReached && !g.isArchived).toList(growable: false);

  List<SavingsGoal> get reached =>
      goals.where((g) => g.isReached || g.isArchived).toList(growable: false);

  SavingsGoal? byId(String id) {
    for (final goal in goals) {
      if (goal.id == id) {
        return goal;
      }
    }
    return null;
  }

  GoalsState copyWith({
    PlanStatus? status,
    List<SavingsGoal>? goals,
    PlanFailure? failure,
    bool clearFailure = false,
  }) => GoalsState(
    status: status ?? this.status,
    goals: goals ?? this.goals,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, goals, failure];
}

class GoalsCubit extends Cubit<GoalsState> {
  GoalsCubit({
    required RecordStore<SavingsGoal> goals,
    required GoalService service,
  }) : _goals = goals,
       _service = service,
       super(const GoalsState());

  final RecordStore<SavingsGoal> _goals;
  final GoalService _service;
  StreamSubscription<List<SavingsGoal>>? _subscription;

  void load() {
    unawaited(_subscription?.cancel());
    _subscription = _goals.watchAll().listen(
      (goals) {
        final sorted = goals.toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        emit(
          state.copyWith(
            status: PlanStatus.ready,
            goals: List.unmodifiable(sorted),
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error('goals', error, stackTrace: stackTrace);
        emit(
          state.copyWith(status: PlanStatus.failure, failure: PlanFailure.load),
        );
      },
    );
  }

  Future<bool> save({
    required String name,
    required Money target,
    required String iconKey,
    required int colorValue,
    String? id,
    DateTime? deadline,
    String? linkedAccountId,
  }) async =>
      await _run(() async {
        await _service.saveGoal(
          id: id,
          name: name,
          target: target,
          iconKey: iconKey,
          colorValue: colorValue,
          deadline: deadline,
          linkedAccountId: linkedAccountId,
        );
        return true;
      }) ??
      false;

  Future<bool> addEntry({
    required String goalId,
    required Money amount,
    required DateTime date,
    String? note,
  }) async =>
      await _run(() async {
        await _service.addEntry(
          goalId: goalId,
          amount: amount,
          date: date,
          note: note,
        );
        return true;
      }) ??
      false;

  Future<SavingsGoal?> delete(String goalId) async {
    final goal = state.byId(goalId);
    final ok = await _run(() async {
      await _service.deleteGoal(goalId);
      return true;
    });
    return ok == true ? goal : null;
  }

  Future<void> restore(SavingsGoal goal) =>
      _run(() => _service.restoreGoal(goal));

  Future<T?> _run<T>(Future<T> Function() action) {
    emit(state.copyWith(clearFailure: true));
    return runPlanAction(
      'goals',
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

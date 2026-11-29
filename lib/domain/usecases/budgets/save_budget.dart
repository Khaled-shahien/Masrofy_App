import 'package:uuid/uuid.dart';

import '../../entities/budget.dart';
import '../../entities/budget_period.dart';
import '../../entities/transaction_type.dart';
import '../../repositories/budget_repository.dart';
import '../../repositories/category_repository.dart';
import '../../value_objects/calendar_week.dart';
import '../../value_objects/money.dart';
import 'budget_usecase_exception.dart';

class SaveBudgetInput {
  const SaveBudgetInput({
    required this.categoryId,
    required this.amount,
    required this.period,
    this.id,
    this.note,
    this.cadence = BudgetCadence.monthly,
    this.startDate,
    this.endDate,
  });

  final String? id;
  final String categoryId;
  final Money amount;

  /// The month of a monthly budget (ignored for other cadences).
  final BudgetPeriod period;
  final String? note;
  final BudgetCadence cadence;

  /// Weekly: any day of the first week (stored as that week's start).
  /// Custom: first day of the range.
  final DateTime? startDate;

  /// Custom: last day of the range (inclusive).
  final DateTime? endDate;
}

/// Longest custom budget range accepted.
const maxCustomBudgetDays = 366;

/// Validates and persists category budgets (monthly, weekly or custom).
class SaveBudget {
  SaveBudget({
    required this._budgetRepository,
    required CategoryRepository categoryRepository,
    String Function()? generateId,
    DateTime Function()? now,
    int Function()? firstWeekday,
  }) : _categoryRepository = categoryRepository,
       _generateId = generateId ?? const Uuid().v4,
       _now = now ?? DateTime.now,
       _firstWeekday = firstWeekday ?? (() => DateTime.monday);

  final int Function() _firstWeekday;

  final BudgetRepository _budgetRepository;
  final CategoryRepository _categoryRepository;
  final String Function() _generateId;
  final DateTime Function() _now;

  Future<void> call(SaveBudgetInput input) async {
    if (input.amount < Money.minInput || input.amount > Money.maxInput) {
      throw const InvalidBudgetException(
        'Budget amount is out of range.',
      );
    }
    if (input.categoryId.trim().isEmpty) {
      throw const BudgetCategoryException('Budget category is required.');
    }

    final categories = await _categoryRepository.getCategories(
      includeHidden: true,
    );
    final matching = categories.where(
      (category) => category.id == input.categoryId,
    );
    if (matching.isEmpty) {
      throw const BudgetCategoryException('Budget category was not found.');
    }
    final category = matching.single;
    if (category.type != TransactionType.expense) {
      throw const BudgetCategoryException(
        'Only expense categories can have budgets.',
      );
    }

    final DateTime? start;
    final DateTime? end;
    switch (input.cadence) {
      case BudgetCadence.monthly:
        start = null;
        end = null;
      case BudgetCadence.weekly:
        final day = input.startDate;
        if (day == null) {
          throw const InvalidBudgetException('A weekly budget needs a start.');
        }
        start = startOfWeek(day, firstWeekday: _firstWeekday());
        end = null;
      case BudgetCadence.custom:
        final from = input.startDate;
        final to = input.endDate;
        if (from == null || to == null) {
          throw const InvalidBudgetException('A custom budget needs dates.');
        }
        start = DateTime(from.year, from.month, from.day);
        end = DateTime(to.year, to.month, to.day);
        final days =
            DateTime.utc(end.year, end.month, end.day)
                .difference(DateTime.utc(start.year, start.month, start.day))
                .inDays +
            1;
        if (days < 1 || days > maxCustomBudgetDays) {
          throw const InvalidBudgetException('Invalid custom budget range.');
        }
    }
    final candidate = Budget(
      id: input.id ?? '',
      categoryId: input.categoryId,
      amount: input.amount,
      period: input.cadence == BudgetCadence.monthly
          ? input.period
          : BudgetPeriod.fromDate(start!),
      cadence: input.cadence,
      startDate: start,
      endDate: end,
      createdAt: DateTime(0),
      updatedAt: DateTime(0),
    );

    final existing = await _budgetRepository.getBudgets(
      includeArchived: true,
    );
    final duplicate = existing.any(
      (budget) =>
          budget.categoryId == input.categoryId &&
          budget.id != input.id &&
          !budget.isArchived &&
          _conflicts(budget, candidate),
    );
    if (duplicate) {
      throw const DuplicateBudgetException(
        'A budget already exists for this category and month.',
      );
    }

    final now = _now();
    final id = input.id ?? _generateId();
    final current = input.id == null ? null : _findBudget(existing, input.id!);

    await _budgetRepository.saveBudget(
      candidate.copyWith(
        id: id,
        note: _blankToNull(input.note),
        isArchived: current?.isArchived ?? false,
        createdAt: current?.createdAt ?? now,
        updatedAt: now,
      ),
    );
  }
}

/// One active limit per category and cadence at a time: the same month,
/// any other weekly budget, or an overlapping custom range.
bool _conflicts(Budget existing, Budget candidate) {
  if (existing.cadence != candidate.cadence) {
    return false;
  }
  return switch (candidate.cadence) {
    BudgetCadence.monthly => existing.period == candidate.period,
    BudgetCadence.weekly => true,
    BudgetCadence.custom => existing.customWindow!.overlaps(
      candidate.customWindow!,
    ),
  };
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

Budget? _findBudget(Iterable<Budget> budgets, String id) {
  for (final budget in budgets) {
    if (budget.id == id) {
      return budget;
    }
  }
  return null;
}

import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';
import 'budget.dart';

/// Classifies budget consumption for user-facing status presentation.
enum BudgetStatus { safe, approaching, exceeded }

/// Calculated progress for one category budget over its current window.
class BudgetProgress extends Equatable {
  const BudgetProgress({
    required this.budget,
    required this.spentAmount,
    required this.remainingAmount,
    required this.progressRatio,
    required this.status,
    required this.window,
  });

  final Budget budget;
  final Money spentAmount;
  final Money remainingAmount;
  final double progressRatio;
  final BudgetStatus status;

  /// The days whose spending was counted.
  final BudgetWindow window;

  int get progressPercentage => (progressRatio * 100).round();

  @override
  List<Object?> get props => [
    budget,
    spentAmount,
    remainingAmount,
    progressRatio,
    status,
    window,
  ];
}

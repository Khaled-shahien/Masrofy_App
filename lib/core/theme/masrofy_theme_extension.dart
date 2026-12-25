import 'package:flutter/material.dart';

/// Colours with a meaning of their own, beyond the [ColorScheme].
@immutable
class MasrofyThemeExtension extends ThemeExtension<MasrofyThemeExtension> {
  const MasrofyThemeExtension({
    required this.income,
    required this.expense,
    required this.chartIncome,
    required this.chartExpense,
    required this.savings,
    required this.warning,
    required this.success,
    required this.danger,
    required this.info,
    required this.budgetSafe,
    required this.budgetWarning,
    required this.budgetExceeded,
    required this.elevatedSurface,
    required this.cardBorder,
    required this.divider,
    required this.subtleText,
    required this.maskedAmount,
    required this.disabled,
    required this.heroStart,
    required this.heroEnd,
    required this.onHero,
    required this.onHeroMuted,
    required this.heroAccent,
  });

  final Color income;
  final Color expense;

  /// Chart marks for income and spending. Separate from the text colors:
  /// this pair stays apart for color-blind readers on each surface.
  final Color chartIncome;
  final Color chartExpense;
  final Color savings;
  final Color warning;
  final Color success;
  final Color danger;
  final Color info;
  final Color budgetSafe;
  final Color budgetWarning;
  final Color budgetExceeded;
  final Color elevatedSurface;
  final Color cardBorder;
  final Color divider;
  final Color subtleText;
  final Color maskedAmount;
  final Color disabled;

  /// The one strong surface per screen: a gradient from [heroStart] to
  /// [heroEnd] with [onHero] text. [onHeroMuted] is for labels on it and
  /// [heroAccent] for progress and highlights.
  final Color heroStart;
  final Color heroEnd;
  final Color onHero;
  final Color onHeroMuted;
  final Color heroAccent;

  LinearGradient get heroGradient => LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [heroStart, heroEnd],
  );

  @override
  MasrofyThemeExtension copyWith({
    Color? income,
    Color? expense,
    Color? chartIncome,
    Color? chartExpense,
    Color? savings,
    Color? warning,
    Color? success,
    Color? danger,
    Color? info,
    Color? budgetSafe,
    Color? budgetWarning,
    Color? budgetExceeded,
    Color? elevatedSurface,
    Color? cardBorder,
    Color? divider,
    Color? subtleText,
    Color? maskedAmount,
    Color? disabled,
    Color? heroStart,
    Color? heroEnd,
    Color? onHero,
    Color? onHeroMuted,
    Color? heroAccent,
  }) {
    return MasrofyThemeExtension(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      chartIncome: chartIncome ?? this.chartIncome,
      chartExpense: chartExpense ?? this.chartExpense,
      savings: savings ?? this.savings,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      budgetSafe: budgetSafe ?? this.budgetSafe,
      budgetWarning: budgetWarning ?? this.budgetWarning,
      budgetExceeded: budgetExceeded ?? this.budgetExceeded,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      cardBorder: cardBorder ?? this.cardBorder,
      divider: divider ?? this.divider,
      subtleText: subtleText ?? this.subtleText,
      maskedAmount: maskedAmount ?? this.maskedAmount,
      disabled: disabled ?? this.disabled,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      onHero: onHero ?? this.onHero,
      onHeroMuted: onHeroMuted ?? this.onHeroMuted,
      heroAccent: heroAccent ?? this.heroAccent,
    );
  }

  @override
  MasrofyThemeExtension lerp(
    ThemeExtension<MasrofyThemeExtension>? other,
    double t,
  ) {
    if (other is! MasrofyThemeExtension) {
      return this;
    }

    return MasrofyThemeExtension(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      chartIncome: Color.lerp(chartIncome, other.chartIncome, t)!,
      chartExpense: Color.lerp(chartExpense, other.chartExpense, t)!,
      savings: Color.lerp(savings, other.savings, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      budgetSafe: Color.lerp(budgetSafe, other.budgetSafe, t)!,
      budgetWarning: Color.lerp(budgetWarning, other.budgetWarning, t)!,
      budgetExceeded: Color.lerp(budgetExceeded, other.budgetExceeded, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      subtleText: Color.lerp(subtleText, other.subtleText, t)!,
      maskedAmount: Color.lerp(maskedAmount, other.maskedAmount, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t)!,
      heroAccent: Color.lerp(heroAccent, other.heroAccent, t)!,
    );
  }
}

extension MasrofyColors on BuildContext {
  /// The app's semantic colours for the current theme.
  MasrofyThemeExtension get appColors =>
      Theme.of(this).extension<MasrofyThemeExtension>()!;
}

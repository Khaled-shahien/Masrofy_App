import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/usecases/insights/month_review.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../cubits/transactions/transactions_state.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/categories/category_visual_registry.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout/grouped_row.dart';
import '../../widgets/layout/hero_card.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/progress_bar.dart';
import '../../widgets/layout/section_header.dart';
import '../../widgets/layout/trailing_slot.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_details_sheet.dart';
import '../../widgets/transactions/transaction_formatters.dart';

/// A short recap of one finished month: what it cost, where the money went
/// and what was out of the ordinary.
class MonthReviewScreen extends StatefulWidget {
  const MonthReviewScreen({this.initialMonth, this.now, super.key});

  /// The last finished month when omitted.
  final DateTime? initialMonth;
  final DateTime Function()? now;

  @override
  State<MonthReviewScreen> createState() => _MonthReviewScreenState();
}

class _MonthReviewScreenState extends State<MonthReviewScreen> {
  late final DateTime _latest = () {
    final now = (widget.now ?? DateTime.now)();
    return DateTime(now.year, now.month - 1);
  }();
  late DateTime _month = switch (widget.initialMonth) {
    final month? when month.isBefore(_latest) => DateTime(
      month.year,
      month.month,
    ),
    _ => _latest,
  };

  void _move(int months) => setState(
    () => _month = DateTime(_month.year, _month.month + months),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.monthReviewTitle)),
      body: BlocBuilder<TransactionsCubit, TransactionsState>(
        builder: (context, state) {
          if (state.status == TransactionsStatus.loading) {
            return const LoadingSkeleton();
          }
          final review = buildMonthReview(
            transactions: state.transactions,
            month: _month,
          );
          final hasEarlier = state.transactions.any(
            (transaction) => transaction.date.isBefore(_month),
          );
          final categories = {
            for (final category in state.categories) category.id: category,
          };
          return LayoutBuilder(
            builder: (context, constraints) => ListView(
              padding: responsivePagePadding(
                constraints,
              ).copyWith(top: AppSpacing.xs, bottom: AppSpacing.xl),
              children: [
                _MonthSwitcher(
                  month: _month,
                  onPrevious: hasEarlier ? () => _move(-1) : null,
                  onNext: _month.isBefore(_latest) ? () => _move(1) : null,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (review == null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xl),
                    child: EmptyState(
                      icon: Icons.auto_stories_outlined,
                      title: l10n.monthReviewEmptyTitle,
                      body: l10n.monthReviewEmptyBody,
                    ),
                  )
                else
                  ..._sections(context, l10n, review, categories),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _sections(
    BuildContext context,
    AppLocalizations l10n,
    MonthReview review,
    Map<String, Category> categories,
  ) {
    String name(String id) => switch (categories[id]) {
      final category? => localizedCategoryName(l10n, category),
      null => l10n.unknownCategory,
    };
    final moments = <Widget>[
      if (review.biggestExpense case final expense?)
        _Moment(
          key: const ValueKey('review-biggest-expense'),
          icon: Icons.shopping_bag_outlined,
          title: l10n.monthReviewBiggestExpense,
          detail: l10n.details([
            if (expense.note case final note? when note.trim().isNotEmpty)
              note.trim()
            else
              name(expense.categoryId),
            formatShortDate(expense.date, localeName: l10n.localeName),
          ]),
          amount: expense.amount,
          onTap: () => _open(context, expense, categories),
        ),
      if (review.biggestDay case final day?)
        _Moment(
          icon: Icons.local_fire_department_outlined,
          title: l10n.monthReviewBiggestDay,
          detail: DateFormat.MMMMEEEEd(l10n.localeName).format(day),
          amount: review.biggestDaySpent,
        ),
      if (review.mostRisen case final risen?)
        _Moment(
          icon: Icons.trending_up,
          title: l10n.monthReviewRisen(name(risen.categoryId)),
          detail: l10n.monthReviewMoreThanBefore(
            formatMoneyIn(context, risen.change),
          ),
        ),
      if (review.mostFallen case final fallen?)
        _Moment(
          icon: Icons.trending_down,
          title: l10n.monthReviewFallen(name(fallen.categoryId)),
          detail: l10n.monthReviewLessThanBefore(
            formatMoneyIn(context, fallen.change.abs()),
          ),
        ),
      if (review.noSpendDays > 0)
        _Moment(
          icon: Icons.spa_outlined,
          title: l10n.digits(l10n.monthReviewQuietDays(review.noSpendDays)),
          detail: l10n.monthReviewQuietDaysHint,
        ),
    ];
    return [
      _ReviewHero(review: review),
      if (review.topCategories.isNotEmpty) ...[
        SectionHeader(l10n.monthReviewWhere),
        GroupedCard(
          children: [
            for (final category in review.topCategories)
              _CategoryRow(
                name: name(category.categoryId),
                category: categories[category.categoryId],
                spent: category.spent,
                ratio: category.spent.ratioTo(review.spent),
              ),
          ],
        ),
      ],
      if (moments.isNotEmpty) ...[
        SectionHeader(l10n.monthReviewMoments),
        GroupedCard(children: moments),
      ],
    ];
  }

  void _open(
    BuildContext context,
    FinancialTransaction transaction,
    Map<String, Category> categories,
  ) => showTransactionDetails(
    context,
    transaction,
    categories[transaction.categoryId],
  );
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        IconButton(
          key: const ValueKey('review-previous-month'),
          tooltip: l10n.budgetPreviousMonth,
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              DateFormat.yMMMM(l10n.localeName).format(month),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('review-next-month'),
          tooltip: l10n.budgetNextMonth,
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _ReviewHero extends StatelessWidget {
  const _ReviewHero({required this.review});

  final MonthReview review;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final muted = textTheme.bodyMedium?.copyWith(color: colors.onHeroMuted);
    final before = review.spentBefore;
    final change = before == null ? null : review.spent - before;
    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.monthReviewSpent, style: muted),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: AnimatedMoneyText(
              review.spent,
              style: textTheme.displaySmall?.copyWith(color: colors.onHero),
            ),
          ),
          if (change != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              change.isZero
                  ? l10n.monthReviewSameAsBefore
                  : change.isPositive
                  ? l10n.monthReviewMoreThanBefore(
                      formatMoneyIn(context, change),
                    )
                  : l10n.monthReviewLessThanBefore(
                      formatMoneyIn(context, change.abs()),
                    ),
              style: textTheme.bodyMedium?.copyWith(color: colors.heroAccent),
            ),
          ],
          if (review.income.isPositive) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              review.left.isNegative
                  ? l10n.monthReviewOverIncome(
                      formatMoneyIn(context, review.left.abs()),
                      formatMoneyIn(context, review.income),
                    )
                  : l10n.monthReviewKept(
                      formatMoneyIn(context, review.left),
                      formatMoneyIn(context, review.income),
                    ),
              style: textTheme.bodyLarge?.copyWith(color: colors.onHero),
            ),
            const SizedBox(height: AppSpacing.xs),
            ProgressBar(
              value: review.spent.ratioTo(review.income),
              color: colors.heroAccent,
              trackColor: colors.onHero.withValues(alpha: 0.2),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.category,
    required this.spent,
    required this.ratio,
  });

  final String name;
  final Category? category;
  final Money spent;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final color = category == null
        ? Theme.of(context).colorScheme.outline
        : Color(category!.colorValue);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            IconBadge(
              icon: category == null
                  ? Icons.category_outlined
                  : categoryIconFor(category!.iconKey),
              color: color,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xs,
                children: [
                  Text(name, style: textTheme.titleSmall),
                  ProgressBar(value: ratio, color: readableOn(context, color)),
                ],
              ),
            ),
            TrailingSlot(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MoneyText(spent, style: textTheme.titleSmall),
                  Text(
                    l10n.digits('${(ratio * 100).round()}%'),
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Moment extends StatelessWidget {
  const _Moment({
    required this.icon,
    required this.title,
    required this.detail,
    this.amount,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Money? amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final amount = this.amount;
    return ListTile(
      leading: IconBadge(
        icon: icon,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(title),
      subtitle: Text(detail),
      trailing: amount == null
          ? null
          : TrailingSlot(
              child: MoneyText(
                amount,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
      onTap: onTap,
    );
  }
}

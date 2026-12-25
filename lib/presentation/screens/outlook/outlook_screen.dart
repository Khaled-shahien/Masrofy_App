import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/usecases/debts/circle_schedule.dart';
import '../../../domain/usecases/outlook/spending_outlook.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../widgets/day_change_builder.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout/grouped_row.dart';
import '../../widgets/layout/hero_card.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/progress_bar.dart';
import '../../widgets/layout/section_header.dart';
import '../../widgets/layout/trailing_slot.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_formatters.dart';
import '../dashboard/dashboard_outlook_card.dart';

/// Explains the daily share on Home and shows what is coming.
class OutlookScreen extends StatelessWidget {
  const OutlookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.outlookPageTitle)),
      body: DayChangeBuilder(
        builder: (context, today) {
          final outlook = watchSpendingOutlook(
            context,
            transactions: context.select(
              (TransactionsCubit cubit) => cubit.state.transactions,
            ),
            today: today,
          );
          if (outlook == null) {
            return EmptyState(
              icon: Icons.event_available_outlined,
              title: l10n.outlookPageTitle,
              body: l10n.outlookTimelineEmpty,
              action: const _AddBillsButton(),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) => ListView(
              padding: responsivePagePadding(
                constraints,
              ).copyWith(top: AppSpacing.xs, bottom: AppSpacing.xl),
              children: [
                _TodayHero(outlook: outlook),
                if (outlook.firstShortage case final shortage?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _ShortageNotice(event: shortage),
                ],
                SectionHeader(l10n.outlookHowTitle),
                _Breakdown(outlook: outlook),
                if (outlook.expectedAtEnd case final expected?)
                  _Expectation(expected: expected, lastDay: outlook.lastDay),
                SectionHeader(l10n.outlookTimelineTitle),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    outlook.events.isEmpty
                        ? l10n.outlookTimelineEmpty
                        : l10n.outlookTimelineHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (outlook.events.isEmpty)
                  const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _AddBillsButton(),
                  )
                else
                  GroupedCard(
                    children: [
                      for (final event in outlook.events)
                        _EventRow(event: event),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AddBillsButton extends StatelessWidget {
  const _AddBillsButton();

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: () => context.go('${AppRoutes.plan}?tab=1'),
    icon: const Icon(Icons.event_repeat),
    label: Text(AppLocalizations.of(context).addBill),
  );
}

class _TodayHero extends StatelessWidget {
  const _TodayHero({required this.outlook});

  final SpendingOutlook outlook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodyMedium?.copyWith(color: colors.onHeroMuted);
    final left = outlook.leftToday.isNegative ? Money.zero : outlook.leftToday;
    final lastDay = formatShortDate(
      outlook.lastDay,
      localeName: l10n.localeName,
    );
    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.outlookTodayTitle, style: muted),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: MoneyText(
              left,
              style: textTheme.displaySmall?.copyWith(color: colors.onHero),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ProgressBar(
            value: outlook.usedToday,
            color: colors.heroAccent,
            trackColor: colors.onHero.withValues(alpha: 0.18),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            outlook.isShort
                ? l10n.outlookShortBody(
                    formatMoneyIn(context, outlook.free.abs()),
                    lastDay,
                  )
                : outlook.leftToday.isNegative
                ? l10n.outlookOverToday(
                    formatMoneyIn(context, outlook.leftToday.abs()),
                  )
                : l10n.outlookUntil(lastDay),
            style: muted,
          ),
        ],
      ),
    );
  }
}

class _ShortageNotice extends StatelessWidget {
  const _ShortageNotice({required this.event});

  final OutlookEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            IconBadge(
              icon: Icons.warning_amber_rounded,
              color: context.appColors.danger,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.outlookShortageWarning(
                  formatShortDate(event.dueDate, localeName: l10n.localeName),
                  event.rule.title,
                ),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.outlook});

  final SpendingOutlook outlook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final income = outlook.nextIncome;
    return GroupedCard(
      dividerIndent: AppSpacing.md,
      children: [
        _Line(
          label: l10n.outlookSpendable,
          hint: l10n.outlookSpendableHint,
          value: outlook.spendable,
        ),
        _Line(label: l10n.outlookCommitted, value: -outlook.committed),
        _Line(label: l10n.outlookFree, value: outlook.free, strong: true),
        _Line(
          label: l10n.digits(l10n.outlookDaysLeft(outlook.daysLeft)),
          hint: income == null
              ? l10n.outlookUntilMonthEnd
              : isCircleRule(income)
              ? l10n.outlookUntilCircle(income.title)
              : l10n.outlookUntilIncome(income.title),
        ),
        if (outlook.spentToday.isPositive)
          _Line(label: l10n.outlookSpentToday, value: outlook.spentToday),
        _Line(
          label: l10n.outlookDailyShare,
          value: outlook.dayLimit,
          strong: true,
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    this.value,
    this.hint,
    this.strong = false,
  });

  final String label;
  final String? hint;
  final Money? value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = strong ? textTheme.titleMedium : textTheme.bodyLarge;
    final hint = this.hint;
    final value = this.value;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: style),
                  if (hint != null) Text(hint, style: textTheme.bodySmall),
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: AppSpacing.sm),
              TrailingSlot(
                child: MoneyText(value, style: style, textAlign: TextAlign.end),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Expectation extends StatelessWidget {
  const _Expectation({required this.expected, required this.lastDay});

  final Money expected;
  final DateTime lastDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = formatShortDate(lastDay, localeName: l10n.localeName);
    // Whole pounds: an estimate with piasters looks more exact than it is.
    final amount = formatMoneyIn(
      context,
      Money.minor(
        expected.abs().minorUnits ~/ Money.minorPerMajor * Money.minorPerMajor,
      ),
    );
    final short = expected.isNegative;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            short ? Icons.trending_down : Icons.trending_up,
            size: AppIconSizes.ml,
            color: short
                ? context.appColors.budgetWarning
                : context.appColors.success,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              short
                  ? l10n.outlookExpectedShort(amount, date)
                  : l10n.outlookExpectedLeft(amount, date),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final OutlookEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final short = event.balanceAfter.isNegative;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            IconBadge(
              icon: event.isIncome ? Icons.south_west : Icons.event_repeat,
              color: event.isIncome ? colors.income : colors.info,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.rule.title, style: textTheme.titleMedium),
                  Text(
                    l10n.details([
                      formatShortDate(
                        event.dueDate,
                        localeName: l10n.localeName,
                      ),
                      if (event.isOverdue) l10n.outlookOverdue,
                    ]),
                    style: textTheme.bodySmall?.copyWith(
                      color: event.isOverdue ? colors.danger : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            TrailingSlot(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MoneyText(
                    event.effect,
                    textAlign: TextAlign.end,
                    style: textTheme.titleMedium?.copyWith(
                      color: event.isIncome ? colors.income : null,
                    ),
                  ),
                  Text(
                    l10n.outlookBalanceAfter(
                      formatMoneyIn(context, event.balanceAfter),
                    ),
                    textAlign: TextAlign.end,
                    style: textTheme.bodySmall?.copyWith(
                      color: short ? colors.danger : null,
                    ),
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

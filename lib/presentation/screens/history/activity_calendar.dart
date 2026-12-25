import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/calendar/month_calendar.dart';
import '../../../domain/usecases/debts/circle_schedule.dart';
import '../../../domain/usecases/recurring/recurring_service.dart';
import '../../../domain/value_objects/calendar_week.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/plan/bills_cubit.dart';
import '../../models/transaction_row.dart';
import '../../widgets/layout/grouped_row.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_list_tile.dart';

/// Month grid of activity and bill due dates, with the chosen day's
/// entries below it. Weeks start on Saturday in Arabic and Monday in
/// English (DECISIONS D-011).
class ActivityCalendar extends StatefulWidget {
  const ActivityCalendar({
    required this.transactions,
    required this.categoriesById,
    required this.onTransactionTap,
    this.now,
    super.key,
  });

  final List<FinancialTransaction> transactions;
  final Map<String, Category> categoriesById;
  final void Function(FinancialTransaction transaction) onTransactionTap;

  /// Overrides the current time (tests).
  final DateTime Function()? now;

  @override
  State<ActivityCalendar> createState() => _ActivityCalendarState();
}

class _ActivityCalendarState extends State<ActivityCalendar> {
  late DateTime _month;
  late DateTime _selected;

  DateTime get _today {
    final now = (widget.now ?? DateTime.now)();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _selected = _today;
    _month = DateTime(_selected.year, _selected.month);
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      final today = _today;
      _selected = today.year == _month.year && today.month == _month.month
          ? today
          : _month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final rules = context.select<BillsCubit, List<BillView>>(
      (cubit) => cubit.state.bills,
    );
    final debts = context.select<AccountsCubit, List<Debt>>(
      (cubit) => cubit.state.debts,
    );
    final calendar = buildMonthCalendar(
      month: _month,
      transactions: widget.transactions,
      rules: [
        for (final bill in rules) bill.rule,
        ...circleRules(debts),
      ],
      today: _today,
      firstWeekday: firstWeekdayForLanguage(l10n.localeName),
    );
    final day = calendar.dayOf(_selected) ?? calendar.dayOf(_month)!;
    final monthLabel = intl.DateFormat.yMMMM(l10n.localeName).format(_month);
    final weekdayFormat = intl.DateFormat.E(l10n.localeName);
    final weekdays = [for (final d in calendar.weeks.first) d.date];

    var busiest = 0;
    for (final cell in calendar.weeks.expand((week) => week)) {
      if (cell.inMonth && cell.expense.minorUnits > busiest) {
        busiest = cell.expense.minorUnits;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      key: const ValueKey('calendar-previous-month'),
                      tooltip: l10n.calendarPreviousMonth,
                      onPressed: () => _changeMonth(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          monthLabel,
                          key: const ValueKey('calendar-month-label'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('calendar-next-month'),
                      tooltip: l10n.calendarNextMonth,
                      onPressed: () => _changeMonth(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                _MonthTotals(calendar: calendar),
                const SizedBox(height: AppSpacing.sm),
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (final date in weekdays)
                        Expanded(
                          child: Text(
                            weekdayFormat.format(date),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                for (final week in calendar.weeks)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final cell in week)
                        Expanded(
                          child: _DayCell(
                            day: cell,
                            heat: busiest == 0
                                ? 0
                                : cell.expense.minorUnits / busiest,
                            selected: cell.inMonth && cell.date == day.date,
                            onTap: cell.inMonth
                                ? () => setState(() => _selected = cell.date)
                                : null,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DayDetails(
          day: day,
          categoriesById: widget.categoriesById,
          onTransactionTap: widget.onTransactionTap,
        ),
      ],
    );
  }
}

class _MonthTotals extends StatelessWidget {
  const _MonthTotals({required this.calendar});

  final MonthCalendar calendar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    Widget total(String label, Money value, Color color, String key) {
      return Expanded(
        child: Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            MoneyText(
              value,
              key: ValueKey(key),
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: color),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          total(
            l10n.calendarIncome,
            calendar.income,
            colors.income,
            'calendar-month-income',
          ),
          total(
            l10n.calendarExpenses,
            calendar.expense,
            colors.expense,
            'calendar-month-expense',
          ),
          total(
            l10n.calendarNet,
            calendar.net,
            calendar.net.isNegative ? colors.expense : colors.income,
            'calendar-month-net',
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.heat,
    required this.selected,
    required this.onTap,
  });

  final CalendarDay day;

  /// Spending relative to the busiest day of the month, 0 to 1. Tints the
  /// day so an expensive one stands out before reading any number.
  final double heat;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final scheme = theme.colorScheme;
    final hasOverdue = day.bills.any(
      (b) => b.state == CalendarDueState.overdue,
    );
    final openBills = day.openBills.length;

    if (!day.inMonth) {
      return ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Text(
            AppLocalizations.of(context).digits('${day.date.day}'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final label = [
      intl.DateFormat.MMMMEEEEd(l10n.localeName).format(day.date),
      if (day.isToday) l10n.calendarToday,
      if (!day.expense.isZero)
        l10n.calendarSemanticsExpense(formatMoneyIn(context, day.expense)),
      if (!day.income.isZero)
        l10n.calendarSemanticsIncome(formatMoneyIn(context, day.income)),
      if (openBills > 0) l10n.digits(l10n.calendarSemanticsBills(openBills)),
      if (hasOverdue) l10n.calendarOverdue,
    ].join(', ');

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey(
          'calendar-day-${day.date.year}-${day.date.month}-${day.date.day}',
        ),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Container(
            margin: const EdgeInsets.all(1),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primaryContainer
                  : heat > 0
                  ? colors.expense.withValues(alpha: 0.04 + 0.16 * heat)
                  : null,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: day.isToday
                  ? Border.all(color: scheme.primary, width: 1.5)
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.digits('${day.date.day}'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: day.isToday ? FontWeight.bold : null,
                    color: selected ? scheme.onPrimaryContainer : null,
                  ),
                ),
                const SizedBox(height: 2),
                // Shape + color: a filled dot for money out, a ring for
                // money in, a small bill glyph for dues (red when overdue).
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    if (!day.expense.isZero)
                      _Dot(color: colors.expense, filled: true),
                    if (!day.income.isZero)
                      _Dot(color: colors.income, filled: false),
                    if (openBills > 0)
                      Icon(
                        Icons.receipt_outlined,
                        size: 10,
                        color: hasOverdue ? colors.danger : scheme.primary,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : null,
        border: Border.all(color: color, width: 1.5),
      ),
    );
  }
}

class _DayDetails extends StatelessWidget {
  const _DayDetails({
    required this.day,
    required this.categoriesById,
    required this.onTransactionTap,
  });

  final CalendarDay day;
  final Map<String, Category> categoriesById;
  final void Function(FinancialTransaction transaction) onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      key: const ValueKey('calendar-day-details'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          intl.DateFormat.MMMMEEEEd(l10n.localeName).format(day.date),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (day.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              l10n.calendarNothingThisDay,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        if (!day.isEmpty)
          GroupedCard(
            children: [
              for (final bill in day.bills)
                ListTile(
                  key: ValueKey('calendar-bill-${bill.rule.id}'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  leading: IconBadge(
                    icon: _billIcon(bill.state),
                    color: switch (bill.state) {
                      CalendarDueState.paid => context.appColors.success,
                      CalendarDueState.overdue => context.appColors.danger,
                      _ => context.appColors.info,
                    },
                  ),
                  title: Text(bill.rule.title),
                  subtitle: Text(_billStateLabel(l10n, bill.state)),
                  trailing: MoneyText(
                    bill.rule.type == TransactionType.expense
                        ? -bill.rule.amount
                        : bill.rule.amount,
                    style: theme.textTheme.titleMedium,
                  ),
                  onTap: () => context.go(
                    '${AppRoutes.plan}?tab=${isCircleRule(bill.rule) ? 3 : 1}',
                  ),
                ),
              for (final row in groupSplitParts(day.transactions))
                TransactionListTile.row(
                  row,
                  categoriesById: categoriesById,
                  showDate: false,
                  onTap: () => onTransactionTap(row.first),
                ),
            ],
          ),
      ],
    );
  }
}

IconData _billIcon(CalendarDueState state) => switch (state) {
  CalendarDueState.paid => Icons.check_circle_outline,
  CalendarDueState.skipped => Icons.skip_next_outlined,
  CalendarDueState.overdue => Icons.warning_amber_outlined,
  CalendarDueState.due => Icons.receipt_outlined,
};

String _billStateLabel(AppLocalizations l10n, CalendarDueState state) =>
    switch (state) {
      CalendarDueState.paid => l10n.calendarBillPaid,
      CalendarDueState.skipped => l10n.calendarBillSkipped,
      CalendarDueState.overdue => l10n.calendarOverdue,
      CalendarDueState.due => l10n.calendarBillDue,
    };

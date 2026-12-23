import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/dashboard_summary.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/money_text.dart';

enum _Period { today, week, month }

/// Spending and income for one period at a time.
///
/// Three cards side by side repeated the same layout and showed the month
/// twice; one card with a switch keeps the answer above the fold.
class DashboardPeriodCard extends StatefulWidget {
  const DashboardPeriodCard({required this.summary, super.key});

  final DashboardSummary summary;

  @override
  State<DashboardPeriodCard> createState() => _DashboardPeriodCardState();
}

class _DashboardPeriodCardState extends State<DashboardPeriodCard> {
  var _period = _Period.month;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    final textTheme = Theme.of(context).textTheme;
    final totals = switch (_period) {
      _Period.today => widget.summary.today,
      _Period.week => widget.summary.week,
      _Period.month => widget.summary.month,
    };
    final metrics = [
      _Metric(
        icon: Icons.south_west,
        label: l10n.summaryExpense,
        value: totals.expense,
        color: colors.expense,
      ),
      _Metric(
        icon: Icons.north_east,
        label: l10n.summaryIncome,
        value: totals.income,
        color: colors.income,
      ),
    ];
    return Card(
      key: const ValueKey('dashboard-period-card'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<_Period>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: _Period.today,
                  label: Text(l10n.summaryToday),
                ),
                ButtonSegment(
                  value: _Period.week,
                  label: Text(l10n.summaryWeek),
                ),
                ButtonSegment(
                  value: _Period.month,
                  label: Text(l10n.summaryMonth),
                ),
              ],
              selected: {_period},
              onSelectionChanged: (selection) {
                AppFeedback.instance.play(FeedbackCue.selection);
                setState(() => _period = selection.first);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [for (final metric in metrics) Expanded(child: metric)],
            ),
            const Divider(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                Text(l10n.reportsNetLabel, style: textTheme.titleSmall),
                AnimatedMoneyText(
                  totals.net,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Money value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: AppIconSizes.sm, color: color),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(child: Text(label, style: textTheme.labelLarge)),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: AnimatedMoneyText(
              value,
              style: textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

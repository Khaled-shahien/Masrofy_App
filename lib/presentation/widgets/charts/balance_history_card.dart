import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/usecases/accounts/balance_history.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../money_text.dart';
import '../privacy/financial_privacy.dart';
import '../transactions/transaction_formatters.dart';
import 'chart_support.dart';

/// The net position month by month, with the change since the first one.
class BalanceHistoryCard extends StatelessWidget {
  const BalanceHistoryCard({required this.points, super.key});

  /// At least two, oldest first.
  final List<BalancePoint> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final obscure = financialAmountsObscured(context);
    final monthFormat = DateFormat.MMM(l10n.localeName);
    final first = points.first;
    final last = points.last;
    final change = last.net - first.net;
    final since = DateFormat.yMMMM(l10n.localeName).format(first.month);
    final summary = change.isZero
        ? l10n.balanceHistorySame(since)
        : change.isPositive
        ? l10n.balanceHistoryUp(formatMoneyIn(context, change), since)
        : l10n.balanceHistoryDown(formatMoneyIn(context, change.abs()), since);

    // The chart plots pounds as doubles; the text above stays exact.
    final values = [for (final point in points) point.net.major];
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final tick = niceTick(math.max((high - low) / 2, 1));
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final monthStep = math.max(1, (points.length / 5).ceil());
    final color = theme.colorScheme.primary;

    return ChartCard(
      title: l10n.balanceHistoryTitle,
      semanticsLabel: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(summary, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 160,
            // Time runs left to right in both languages, like the digits.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: LineChart(
                LineChartData(
                  minY: (low / tick).floor() * tick,
                  maxY: math.max(
                    (high / tick).ceil() * tick,
                    ((low / tick).floor() + 1) * tick,
                  ),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: tick,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: colors.divider, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: obscure
                        ? const AxisTitles()
                        : AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 48,
                              interval: tick,
                              getTitlesWidget: (value, meta) => SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  formatCompactNumber(
                                    value,
                                    localeName: l10n.localeName,
                                  ),
                                  style: axisStyle,
                                ),
                              ),
                            ),
                          ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.round();
                          // Counted from the end: "now" always has a label.
                          if ((points.length - 1 - index) % monthStep != 0) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            fitInside: SideTitleFitInsideData.fromTitleMeta(
                              meta,
                              distanceFromEdge: 0,
                            ),
                            child: Text(
                              monthFormat.format(points[index].month),
                              style: axisStyle,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                      getTooltipItems: (spots) => [
                        for (final spot in spots)
                          LineTooltipItem(
                            '${monthFormat.format(points[spot.spotIndex].month)}\n'
                            '${formatMoneyIn(context, points[spot.spotIndex].net)}',
                            theme.textTheme.labelMedium!.copyWith(
                              color: theme.colorScheme.onInverseSurface,
                            ),
                          ),
                      ],
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (final (index, value) in values.indexed)
                          FlSpot(index.toDouble(), value),
                      ],
                      color: color,
                      barWidth: 2.5,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        checkToShowDot: (spot, _) =>
                            spot.x == points.length - 1,
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            color.withValues(alpha: 0.2),
                            color.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                duration: chartDuration(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

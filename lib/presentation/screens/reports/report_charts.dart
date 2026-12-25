part of 'reports_screen.dart';

/// Categories shown on their own in the distribution; the rest become
/// "Other" so the slices always add up to the whole.
const _maxSlices = 5;

class _ReportCharts extends StatelessWidget {
  const _ReportCharts({required this.report, required this.categoriesById});

  final ReportData report;
  final Map<String, Category> categoriesById;

  @override
  Widget build(BuildContext context) {
    final charts = [
      if (report.hasExpenses)
        _ExpenseDistributionChart(
          report: report,
          categoriesById: categoriesById,
        ),
      // One day has no trend to draw.
      if (report.timeSeries.length > 1) _TrendChart(report: report),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < AppBreakpoints.tablet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: charts,
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [for (final chart in charts) Expanded(child: chart)],
        );
      },
    );
  }
}

class _ExpenseDistributionChart extends StatelessWidget {
  const _ExpenseDistributionChart({
    required this.report,
    required this.categoriesById,
  });

  final ReportData report;
  final Map<String, Category> categoriesById;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final spending = report.categorySummaries
        .where((summary) => summary.expenseAmount.isPositive)
        .toList(growable: false);
    // Refunds can push a category below zero, so shares are taken from what
    // is drawn, not from the net total.
    final drawn = Money.sum(spending.map((summary) => summary.expenseAmount));
    final shown = spending.length > _maxSlices + 1
        ? spending.take(_maxSlices)
        : spending;
    final rest = drawn - Money.sum(shown.map((s) => s.expenseAmount));
    final slices = [
      for (final summary in shown)
        (
          label: _categoryName(
            localizations,
            categoriesById[summary.categoryId],
          ),
          color: _categoryColor(context, categoriesById[summary.categoryId]),
          amount: summary.expenseAmount,
        ),
      if (rest.isPositive)
        (
          label: localizations.reportsOtherCategories,
          color: scheme.outline,
          amount: rest,
        ),
    ];
    String percent(Money amount) =>
        localizations.digits('${(amount.ratioTo(drawn) * 100).round()}%');

    return _ChartCard(
      title: localizations.reportsDistributionTitle,
      semanticsLabel: [
        for (final slice in slices) '${slice.label} ${percent(slice.amount)}',
      ].join('، '),
      child: Column(
        children: [
          SizedBox(
            height: 176,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    startDegreeOffset: -90,
                    centerSpaceRadius: 58,
                    sectionsSpace: 2,
                    sections: [
                      for (final slice in slices)
                        PieChartSectionData(
                          value: slice.amount.major,
                          color: readableOn(context, slice.color),
                          radius: 22,
                          showTitle: false,
                        ),
                    ],
                  ),
                  duration: _chartDuration(context),
                ),
                SizedBox(
                  width: 100,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MoneyText(
                      drawn,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final slice in slices)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
              child: _LegendRow(
                color: readableOn(context, slice.color),
                label: slice.label,
                value: percent(slice.amount),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.report});

  final ReportData report;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final obscure = financialAmountsObscured(context);
    final points = report.timeSeries;
    // Charts plot pounds as doubles; totals themselves stay exact.
    final maxY = points.fold<double>(
      0,
      (max, point) => math.max(
        max,
        math.max(point.expenseAmount.major, point.incomeAmount.major),
      ),
    );
    final tick = _niceTick(maxY / 3);
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final dayFormat = DateFormat.MMMd(localizations.localeName);
    // About four date labels whatever the length of the period.
    final dayStep = math.max(1, (points.length / 4).ceil());
    final series = [
      (
        label: localizations.summaryExpense,
        color: colors.chartExpense,
        total: report.summary.totalExpense,
      ),
      (
        label: localizations.summaryIncome,
        color: colors.chartIncome,
        total: report.summary.totalIncome,
      ),
    ];

    return _ChartCard(
      title: localizations.reportsTrendTitle,
      semanticsLabel: [
        for (final line in series)
          '${line.label} ${formatMoneyIn(context, line.total)}',
      ].join('، '),
      child: maxY == 0
          ? SizedBox(
              height: 120,
              child: _NoChartData(message: localizations.reportsNoChartData),
            )
          : Column(
              children: [
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    for (final line in series)
                      _LegendRow(color: line.color, label: line.label),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: 200,
                  // Time runs left to right in both languages, like the
                  // digits on the axis.
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: (maxY * 1.05 / tick).ceil() * tick,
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
                                    maxIncluded: false,
                                    getTitlesWidget: (value, meta) =>
                                        SideTitleWidget(
                                          meta: meta,
                                          child: Text(
                                            formatCompactNumber(
                                              value,
                                              localeName:
                                                  localizations.localeName,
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
                              interval: dayStep.toDouble(),
                              getTitlesWidget: (value, meta) {
                                final index = value.round();
                                if (index % dayStep != 0 ||
                                    index >= points.length) {
                                  return const SizedBox.shrink();
                                }
                                return SideTitleWidget(
                                  meta: meta,
                                  fitInside:
                                      SideTitleFitInsideData.fromTitleMeta(
                                        meta,
                                        distanceFromEdge: 0,
                                      ),
                                  child: Text(
                                    dayFormat.format(points[index].date),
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
                            getTooltipColor: (_) =>
                                theme.colorScheme.inverseSurface,
                            getTooltipItems: (spots) => [
                              for (final (i, spot) in spots.indexed)
                                _tooltipItem(
                                  context,
                                  point: points[spot.spotIndex],
                                  isExpense: spot.barIndex == 0,
                                  heading: i == 0
                                      ? '${dayFormat.format(points[spot.spotIndex].date)}\n'
                                      : '',
                                ),
                            ],
                          ),
                        ),
                        lineBarsData: [
                          _line(
                            points,
                            color: colors.chartExpense,
                            // Refunds can make a day's spending negative; the
                            // chart starts at zero, so it shows "no spending".
                            value: (point) => math.max(
                              0,
                              point.expenseAmount.major,
                            ),
                          ),
                          _line(
                            points,
                            color: colors.chartIncome,
                            value: (point) => point.incomeAmount.major,
                          ),
                        ],
                      ),
                      duration: _chartDuration(context),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  /// Formats through [formatMoneyIn] so "hide amounts" covers tooltips too.
  LineTooltipItem _tooltipItem(
    BuildContext context, {
    required TimeSeriesPoint point,
    required bool isExpense,
    required String heading,
  }) {
    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.onInverseSurface,
    );
    final label = isExpense
        ? localizations.summaryExpense
        : localizations.summaryIncome;
    final amount = isExpense ? point.expenseAmount : point.incomeAmount;
    return LineTooltipItem(
      heading,
      style,
      children: [
        TextSpan(
          text: '$label: ${formatMoneyIn(context, amount)}',
          style: style.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  LineChartBarData _line(
    List<TimeSeriesPoint> points, {
    required Color color,
    required double Function(TimeSeriesPoint point) value,
  }) {
    return LineChartBarData(
      spots: [
        for (final (index, point) in points.indexed)
          FlSpot(index.toDouble(), value(point)),
      ],
      color: color,
      barWidth: 2.5,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

/// The next round step (1, 2, 2.5 or 5 × 10ⁿ), so axes read 5K, 10K, 15K
/// instead of 4.67K, 9.33K.
double _niceTick(double raw) {
  if (raw <= 0) {
    return 1;
  }
  final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  for (final step in const [1.0, 2.0, 2.5, 5.0]) {
    if (raw <= step * power) {
      return step * power;
    }
  }
  return 10 * power;
}

Duration _chartDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : AppDurations.standard;

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.color, required this.label, this.value});

  final Color color;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final swatch = Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
    final value = this.value;
    return Row(
      mainAxisSize: value == null ? MainAxisSize.min : MainAxisSize.max,
      children: [
        swatch,
        const SizedBox(width: AppSpacing.xs),
        if (value == null)
          Flexible(child: Text(label, style: style))
        else ...[
          Expanded(child: Text(label, style: style)),
          Text(value, style: style?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.semanticsLabel,
    required this.child,
  });

  final String title;

  /// The chart in words: a screen reader cannot read drawn shapes.
  final String semanticsLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              label: semanticsLabel,
              child: ExcludeSemantics(child: child),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoChartData extends StatelessWidget {
  const _NoChartData({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

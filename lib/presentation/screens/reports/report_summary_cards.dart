part of 'reports_screen.dart';

enum _ReportExportAction { pdf, excel }

/// Period, spending against the period before, income and net.
class _ReportHero extends StatelessWidget {
  const _ReportHero({required this.report, required this.categoriesById});

  final ReportData report;
  final Map<String, Category> categoriesById;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final onColor = Theme.of(context).colorScheme.onPrimaryContainer;
    final summary = report.summary;
    final rangeLabel = _formatRange(localizations, report.range);

    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizations.reportsTitle,
                        style: textTheme.titleLarge?.copyWith(
                          color: onColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        rangeLabel,
                        style: textTheme.bodyMedium?.copyWith(color: onColor),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<_ReportExportAction>(
                  key: const ValueKey('reports-export-menu'),
                  tooltip: localizations.reportsExportMenu,
                  icon: const Icon(Icons.ios_share),
                  iconColor: onColor,
                  onSelected: (action) => _export(context, action, rangeLabel),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _ReportExportAction.pdf,
                      child: Text(localizations.exportReportPdf),
                    ),
                    PopupMenuItem(
                      value: _ReportExportAction.excel,
                      child: Text(localizations.exportTransactionsExcel),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              localizations.summaryExpense,
              style: textTheme.labelLarge?.copyWith(color: onColor),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: AnimatedMoneyText(
                summary.totalExpense,
                style: textTheme.headlineLarge?.copyWith(
                  color: onColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            _ComparisonLine(comparison: summary.comparison, color: onColor),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _HeroFigure(
                    label: localizations.summaryIncome,
                    value: summary.totalIncome,
                    color: onColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _HeroFigure(
                    label: localizations.reportsNetLabel,
                    value: summary.netBalance,
                    color: onColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    _ReportExportAction action,
    String rangeLabel,
  ) async {
    final localizations = AppLocalizations.of(context);
    final service = context.read<DataManagementController>();
    final labels = exportLabelsOf(context);
    try {
      final file = await runWithBlockingProgress(
        context,
        label: localizations.commonPleaseWait,
        task: () async => switch (action) {
          _ReportExportAction.excel => service.buildExcelFrom(
            labels: labels,
            transactions: report.transactions,
            categoriesById: categoriesById,
            localeName: localizations.localeName,
          ),
          _ReportExportAction.pdf => await service.buildPdfFrom(
            labels: labels,
            report: report,
            categoriesById: categoriesById,
            title: localizations.reportsTitle,
            dateRangeLabel: rangeLabel,
            localeName: localizations.localeName,
          ),
        },
      );
      if (action == _ReportExportAction.pdf) {
        await service.sharePdf(file);
        return;
      }
      final location = await service.save(file);
      if (location != null && context.mounted) {
        showAppSnack(
          context,
          localizations.exportSavedMessage(file.fileName),
          cue: FeedbackCue.success,
        );
      }
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('reports', error, stackTrace: stackTrace);
      if (context.mounted) {
        showAppSnack(
          context,
          localizations.exportFailedMessage,
          cue: FeedbackCue.error,
        );
      }
    }
  }
}

/// "20% more than the period before", like for like (DECISIONS D-044).
class _ComparisonLine extends StatelessWidget {
  const _ComparisonLine({required this.comparison, required this.color});

  final ReportComparisonSummary comparison;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final percent = comparison.changePercentage.abs().round();
    final (icon, text) = !comparison.previousExpense.isPositive
        ? (Icons.horizontal_rule, localizations.reportsNoPreviousSpending)
        : percent == 0
        ? (Icons.trending_flat, localizations.reportsSameAsPrevious)
        : comparison.changeAmount.isPositive
        ? (
            Icons.trending_up,
            localizations.digits(
              localizations.reportsMoreThanPrevious(percent),
            ),
          )
        : (
            Icons.trending_down,
            localizations.digits(
              localizations.reportsLessThanPrevious(percent),
            ),
          );
    return Row(
      key: const ValueKey('reports-comparison'),
      children: [
        Icon(icon, size: AppIconSizes.sm, color: color),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroFigure extends StatelessWidget {
  const _HeroFigure({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final Money value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.labelLarge?.copyWith(color: color)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: AnimatedMoneyText(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Secondary figures; rows grow with the text instead of cutting it off.
class _ReportFigures extends StatelessWidget {
  const _ReportFigures({required this.report, required this.categoriesById});

  final ReportData report;
  final Map<String, Category> categoriesById;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final summary = report.summary;
    final highest = summary.highestExpenseTransaction;
    final top = summary.highestSpendingCategory;
    final figures = [
      _FigureCard(
        icon: Icons.calendar_today_outlined,
        label: localizations.reportsDailyAverageLabel,
        value: formatMoneyIn(context, summary.averageDailyExpense),
      ),
      _FigureCard(
        icon: Icons.receipt_long_outlined,
        label: localizations.reportsTransactionsLabel,
        value: localizations.digits('${summary.transactionCount}'),
      ),
      if (highest != null)
        _FigureCard(
          icon: Icons.arrow_circle_up_outlined,
          label: localizations.reportsHighestExpenseLabel,
          value: formatMoneyIn(context, highest.amount),
          detail: _categoryName(
            localizations,
            categoriesById[highest.categoryId],
          ),
        ),
      if (top != null)
        _FigureCard(
          icon: Icons.category_outlined,
          label: localizations.reportsTopCategoryLabel,
          value: _categoryName(localizations, categoriesById[top.categoryId]),
          detail: formatMoneyIn(context, top.expenseAmount),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // One column when large text leaves no room for two.
        final minWidth = MediaQuery.textScalerOf(context).scale(150);
        final columns = (constraints.maxWidth / minWidth).floor().clamp(
          1,
          figures.length,
        );
        return Column(
          spacing: AppSpacing.xs,
          children: [
            for (var i = 0; i < figures.length; i += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [
                    for (var j = i; j < i + columns; j++)
                      Expanded(
                        child: j < figures.length
                            ? figures[j]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FigureCard extends StatelessWidget {
  const _FigureCard({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return MergeSemantics(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: AppIconSizes.sm, color: muted),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      label,
                      style: textTheme.labelLarge?.copyWith(color: muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (detail case final detail?)
                Text(
                  detail,
                  style: textTheme.bodySmall?.copyWith(color: muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One category; opens its transactions in Activity.
class _CategoryReportRow extends StatelessWidget {
  const _CategoryReportRow({
    required this.summary,
    required this.category,
    required this.report,
  });

  final CategorySpendingSummary summary;
  final Category? category;
  final ReportData report;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isIncome =
        !summary.expenseAmount.isPositive && summary.incomeAmount.isPositive;
    final amount = isIncome ? summary.incomeAmount : summary.expenseAmount;
    final ratio = isIncome ? summary.incomeRatio : summary.expenseRatio;
    final percent = (ratio * 100).round();

    return Card(
      child: InkWell(
        key: ValueKey('report-category-${summary.categoryId}'),
        borderRadius: AppRadii.card,
        onTap: () => _openActivity(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.xs,
                      children: [
                        Text(
                          _categoryName(localizations, category),
                          style: textTheme.titleMedium,
                        ),
                        MoneyText(
                          amount,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ExcludeSemantics(
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: ratio.clamp(0, 1).toDouble(),
                        color: _categoryColor(context, category),
                        borderRadius: AppRadii.pill,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      isIncome
                          ? localizations.digits(
                              localizations.reportsIncomeRatio(percent),
                            )
                          : localizations.digits(
                              localizations.reportsExpenseRatio(percent),
                            ),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  void _openActivity(BuildContext context) {
    context.read<TransactionsCubit>().applyFilter(
      TransactionFilter(
        categoryId: summary.categoryId,
        accountId: report.filter.accountId,
        type: report.filter.transactionType,
        startDate: report.range.start,
        endDate: report.range.lastDay,
      ),
    );
    context.go(AppRoutes.history);
  }
}

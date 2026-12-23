part of 'reports_screen.dart';

class _ReportFilters extends StatelessWidget {
  const _ReportFilters({required this.filter, required this.categories});

  final ReportFilter filter;
  final List<Category> categories;

  bool get _isActive => filter != const ReportFilter();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wrap, not Row: at large text sizes the button moves to its
            // own line instead of overflowing.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  localizations.reportsFiltersTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton.icon(
                  key: const ValueKey('reports-clear-filters'),
                  onPressed: _isActive
                      ? context.read<ReportsCubit>().clearFilters
                      : null,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: Text(localizations.reportsClearFilters),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final period in ReportPeriodType.values)
                  ChoiceChip(
                    key: ValueKey('report-period-${period.name}'),
                    label: Text(_periodLabel(localizations, period)),
                    selected: filter.periodType == period,
                    onSelected: (_) => period == ReportPeriodType.custom
                        ? _pickCustomRange(context)
                        : context.read<ReportsCubit>().setPeriod(period),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= AppBreakpoints.tablet;
                final controls = [
                  _CategoryFilter(filter: filter, categories: categories),
                  _WalletFilter(filter: filter),
                  _TypeFilter(filter: filter),
                ];
                return wide
                    ? Row(
                        spacing: AppSpacing.xs,
                        children: [
                          for (final control in controls)
                            Expanded(child: control),
                        ],
                      )
                    : Column(spacing: AppSpacing.xs, children: controls);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: filter.customStart == null || filter.customEnd == null
          ? null
          : DateTimeRange(start: filter.customStart!, end: filter.customEnd!),
    );
    if (selected == null || !context.mounted) {
      return;
    }
    context.read<ReportsCubit>().setCustomRange(selected.start, selected.end);
  }
}

/// Dropdown whose value always follows the cubit.
///
/// A form dropdown keeps its first value, so "clear filters" left the old
/// choice on screen, and a value missing from the list (an account archived
/// since) crashed it. The key ties the widget to the selected value.
class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.name,
    required this.label,
    required this.allLabel,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String name;
  final String label;
  final String allLabel;
  final List<({String id, String label})> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = options.any((option) => option.id == value) ? value! : '';
    return KeyedSubtree(
      key: ValueKey('reports-$name-filter'),
      child: DropdownButtonFormField<String>(
        key: ValueKey('reports-$name-filter-$selected'),
        initialValue: selected,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          DropdownMenuItem(value: '', child: Text(allLabel)),
          for (final option in options)
            DropdownMenuItem(
              value: option.id,
              child: Text(option.label, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (id) => onChanged(id == null || id.isEmpty ? null : id),
      ),
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({required this.filter, required this.categories});

  final ReportFilter filter;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return _FilterDropdown(
      name: 'category',
      label: localizations.reportsCategoryFilter,
      allLabel: localizations.reportsAllCategories,
      options: [
        for (final category in categories)
          (
            id: category.id,
            label: localizedCategoryName(localizations, category),
          ),
      ],
      value: filter.categoryId,
      onChanged: context.read<ReportsCubit>().setCategory,
    );
  }
}

class _WalletFilter extends StatelessWidget {
  const _WalletFilter({required this.filter});

  final ReportFilter filter;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return _FilterDropdown(
      name: 'wallet',
      label: localizations.reportsWalletFilter,
      allLabel: localizations.reportsAllWallets,
      options: [
        for (final account in watchAllAccounts(context))
          (id: account.id, label: localizedAccountName(localizations, account)),
      ],
      value: filter.accountId,
      onChanged: context.read<ReportsCubit>().setAccount,
    );
  }
}

class _TypeFilter extends StatelessWidget {
  const _TypeFilter({required this.filter});

  final ReportFilter filter;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return _FilterDropdown(
      name: 'type',
      label: localizations.reportsTypeFilter,
      allLabel: localizations.reportsAllTypes,
      options: [
        for (final type in TransactionType.values)
          (id: type.name, label: localizedTransactionType(localizations, type)),
      ],
      value: filter.transactionType?.name,
      onChanged: (name) => context.read<ReportsCubit>().setTransactionType(
        TransactionType.values.where((type) => type.name == name).firstOrNull,
      ),
    );
  }
}

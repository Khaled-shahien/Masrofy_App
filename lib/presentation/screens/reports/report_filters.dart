part of 'reports_screen.dart';

class _ReportFilters extends StatelessWidget {
  const _ReportFilters({
    required this.filter,
    required this.categories,
    required this.sidePadding,
  });

  final ReportFilter filter;
  final List<Category> categories;
  final double sidePadding;

  int get _count => [
    filter.categoryId,
    filter.accountId,
    filter.transactionType,
  ].nonNulls.length;

  bool get _isActive => filter != const ReportFilter();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // One line that scrolls: wrapped chips pushed the report itself
        // below the fold.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: sidePadding),
          child: Row(
            spacing: AppSpacing.xs,
            children: [
              Badge(
                isLabelVisible: _count > 0,
                label: Text(localizations.digits('$_count')),
                child: ActionChip(
                  key: const ValueKey('reports-filters-button'),
                  avatar: const Icon(Icons.tune, size: AppIconSizes.sm),
                  label: Text(localizations.reportsFiltersTitle),
                  onPressed: () => _openFilters(context),
                ),
              ),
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
        ),
        if (_isActive)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sidePadding),
            child: Wrap(
              spacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final label in _activeLabels(context))
                  Chip(label: Text(label)),
                TextButton.icon(
                  key: const ValueKey('reports-clear-filters'),
                  onPressed: context.read<ReportsCubit>().clearFilters,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: Text(localizations.reportsClearFilters),
                ),
              ],
            ),
          ),
      ],
    );
  }

  List<String> _activeLabels(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final accountId = filter.accountId;
    return [
      if (filter.categoryId != null)
        _categoryName(
          localizations,
          categories.where((c) => c.id == filter.categoryId).firstOrNull,
        ),
      if (accountId != null)
        accountNameFor(
          localizations,
          context.watch<AccountsCubit>().state,
          accountId,
        ),
      if (filter.transactionType case final type?)
        localizedTransactionType(localizations, type),
    ];
  }

  void _openFilters(BuildContext context) {
    final cubit = context.read<ReportsCubit>();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: BlocBuilder<ReportsCubit, ReportsState>(
            builder: (context, state) {
              final localizations = AppLocalizations.of(context);
              return FormSheetScaffold(
                title: localizations.reportsFiltersTitle,
                action: FilledButton(
                  key: const ValueKey('reports-filters-done'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(localizations.commonConfirm),
                ),
                children: [
                  _CategoryFilter(
                    filter: state.filter,
                    categories: state.categories,
                  ),
                  _WalletFilter(filter: state.filter),
                  _TypeFilter(filter: state.filter),
                ],
              );
            },
          ),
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

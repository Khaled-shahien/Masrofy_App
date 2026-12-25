part of 'history_screen.dart';

/// Search, the way into the filters, and what is currently filtered.
class _ActivitySearch extends StatefulWidget {
  const _ActivitySearch({required this.state});

  final TransactionsState state;

  @override
  State<_ActivitySearch> createState() => _ActivitySearchState();
}

class _ActivitySearchState extends State<_ActivitySearch> {
  late final _searchController = TextEditingController(
    text: widget.state.filter.query,
  );

  @override
  void didUpdateWidget(covariant _ActivitySearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow the filter only when it changed elsewhere (for example "clear
    // filters"). Rewriting the text on every rebuild dropped characters
    // typed during the search delay.
    final query = widget.state.filter.query;
    if (oldWidget.state.filter.query != query &&
        query != _searchController.text) {
      _searchController.text = query;
    }
  }

  void _clearAll() {
    // Also drops text that has not reached the filter yet.
    _searchController.clear();
    context.read<TransactionsCubit>().clearFilters();
  }

  void _search(String query) {
    final l10n = AppLocalizations.of(context);
    final accounts = context.read<AccountsCubit>().state.overview.balances;
    context.read<TransactionsCubit>()
      ..setSearchLabels({
        for (final category in widget.state.categories)
          category.id: localizedCategoryName(l10n, category),
        for (final balance in accounts)
          balance.account.id: localizedAccountName(l10n, balance.account),
      })
      ..updateSearchQuery(query);
  }

  void _openFilters() {
    final cubit = context.read<TransactionsCubit>();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const _FiltersSheet(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = widget.state.filter;
    final count = _panelFilterCount(filter);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('transaction-search-field'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.transactionSearchLabel,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: filter.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.commonClearSearch,
                          onPressed: () {
                            _searchController.clear();
                            context.read<TransactionsCubit>().updateSearchQuery(
                              '',
                            );
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
                onChanged: _search,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Badge(
              isLabelVisible: count > 0,
              label: Text(l10n.digits('$count')),
              child: IconButton.filled(
                key: const ValueKey('history-filters-button'),
                tooltip: count == 0
                    ? l10n.transactionFiltersTitle
                    : l10n.digits(l10n.historyFiltersActive(count)),
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(52),
                  backgroundColor: scheme.surfaceContainerHigh,
                  foregroundColor: scheme.onSurface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.control,
                  ),
                ),
                onPressed: _openFilters,
                icon: const Icon(Icons.tune),
              ),
            ),
          ],
        ),
        if (count > 0) _ActiveFilterChips(state: widget.state),
        if (filter.isActive)
          _FilterResultSummary(
            transactions: widget.state.filteredTransactions,
            onClear: _clearAll,
          ),
      ],
    );
  }
}

/// One removable chip per filter in use, so nobody has to open the sheet to
/// see why a transaction is missing.
class _ActiveFilterChips extends StatelessWidget {
  const _ActiveFilterChips({required this.state});

  final TransactionsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TransactionsCubit>();
    final filter = state.filter;
    final category = state.categories
        .where((c) => c.id == filter.categoryId)
        .firstOrNull;
    final accountId = filter.accountId;
    final accounts = context.watch<AccountsCubit>().state;
    final chips = <(String, VoidCallback)>[
      if (filter.type case final type?)
        (
          localizedTransactionType(l10n, type),
          () => cubit.setTypeFilter(null),
        ),
      if (filter.categoryId != null)
        (
          category == null
              ? l10n.unknownCategory
              : localizedCategoryName(l10n, category),
          () => cubit.setCategoryFilter(null),
        ),
      if (accountId != null)
        (
          accountNameFor(l10n, accounts, accountId),
          () => cubit.setAccountFilter(null),
        ),
      if (_rangeLabel(l10n, filter) case final range?)
        (range, cubit.setDateRange),
      if (filter.minAmount != null || filter.maxAmount != null)
        (
          _amountRangeLabel(context, filter),
          cubit.setAmountRange,
        ),
      if (filter.hasPersonName ?? false)
        (l10n.transactionWithPersonName, () => cubit.setHasPersonName(null)),
      if (filter.hasNote ?? false)
        (l10n.transactionWithNotes, () => cubit.setHasNote(null)),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.xs,
        children: [
          for (final (label, onRemove) in chips)
            InputChip(
              label: Text(label),
              deleteButtonTooltipMessage: l10n.transactionClearFilters,
              onDeleted: onRemove,
            ),
        ],
      ),
    );
  }
}

String? _rangeLabel(AppLocalizations l10n, TransactionFilter filter) {
  final parts = [
    for (final date in [filter.startDate, filter.endDate].nonNulls)
      formatShortDate(date, localeName: l10n.localeName),
  ];
  return parts.isEmpty ? null : parts.join(' - ');
}

String _amountRangeLabel(BuildContext context, TransactionFilter filter) {
  final l10n = AppLocalizations.of(context);
  return l10n.details([
    if (filter.minAmount case final min?)
      '${l10n.transactionMinAmount} ${formatMoneyIn(context, min)}',
    if (filter.maxAmount case final max?)
      '${l10n.transactionMaxAmount} ${formatMoneyIn(context, max)}',
  ]);
}

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet();

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  // Read once: writing the parsed value back while typing turned "12."
  // into "12".
  late final TextEditingController _min;
  late final TextEditingController _max;

  @override
  void initState() {
    super.initState();
    final filter = context.read<TransactionsCubit>().state.filter;
    _min = TextEditingController(text: _amountText(filter.minAmount));
    _max = TextEditingController(text: _amountText(filter.maxAmount));
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _setAmountRange() {
    context.read<TransactionsCubit>().setAmountRange(
      minAmount: Money.tryParse(_min.text),
      maxAmount: Money.tryParse(_max.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TransactionsCubit>();
    return BlocBuilder<TransactionsCubit, TransactionsState>(
      builder: (context, state) {
        final filter = state.filter;
        return FormSheetScaffold(
          title: l10n.transactionFiltersTitle,
          action: FilledButton(
            key: const ValueKey('filters-show-button'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              l10n.digits(
                l10n.historyShowResults(state.filteredTransactions.length),
              ),
            ),
          ),
          children: [
            AppSegmentedControl<TransactionType?>(
              segments: [
                AppSegment(value: null, label: l10n.transactionAllTypes),
                for (final type in TransactionType.values)
                  AppSegment(
                    value: type,
                    label: localizedTransactionType(l10n, type),
                  ),
              ],
              selected: filter.type,
              onChanged: cubit.setTypeFilter,
            ),
            _DateRangeFilter(filter: filter),
            _CategoryFilter(filter: filter, categories: state.categories),
            _WalletFilter(filter: filter),
            Row(
              children: [
                for (final (key, controller, label) in [
                  (
                    'transaction-min-amount-field',
                    _min,
                    l10n.transactionMinAmount,
                  ),
                  (
                    'transaction-max-amount-field',
                    _max,
                    l10n.transactionMaxAmount,
                  ),
                ]) ...[
                  if (controller == _max) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextField(
                      key: ValueKey(key),
                      controller: controller,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(labelText: label),
                      onChanged: (_) => _setAmountRange(),
                    ),
                  ),
                ],
              ],
            ),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                FilterChip(
                  label: Text(l10n.transactionWithPersonName),
                  selected: filter.hasPersonName ?? false,
                  onSelected: (selected) =>
                      cubit.setHasPersonName(selected ? true : null),
                ),
                FilterChip(
                  label: Text(l10n.transactionWithNotes),
                  selected: filter.hasNote ?? false,
                  onSelected: (selected) =>
                      cubit.setHasNote(selected ? true : null),
                ),
              ],
            ),
            if (_panelFilterCount(filter) > 0)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () {
                    _min.clear();
                    _max.clear();
                    cubit.clearFilters();
                  },
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: Text(l10n.transactionClearFilters),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({required this.filter, required this.categories});

  final TransactionFilter filter;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = categories.any((c) => c.id == filter.categoryId)
        ? filter.categoryId!
        : '';
    return DropdownButtonFormField<String>(
      key: ValueKey('transaction-category-filter-$selected'),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.transactionCategoryLabel),
      items: [
        DropdownMenuItem(value: '', child: Text(l10n.transactionAllCategories)),
        for (final category in categories)
          DropdownMenuItem(
            value: category.id,
            child: Text(localizedCategoryName(l10n, category)),
          ),
      ],
      onChanged: (value) => context.read<TransactionsCubit>().setCategoryFilter(
        value == null || value.isEmpty ? null : value,
      ),
    );
  }
}

class _WalletFilter extends StatelessWidget {
  const _WalletFilter({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accounts = watchAllAccounts(context);
    // A deleted account must not be the field's value: that is an error.
    final selected = accounts.any((a) => a.id == filter.accountId)
        ? filter.accountId!
        : '';
    return DropdownButtonFormField<String>(
      key: ValueKey('transaction-wallet-filter-$selected'),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.transactionWalletLabel),
      items: [
        DropdownMenuItem(value: '', child: Text(l10n.transactionAllWallets)),
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Text(
              localizedAccountName(AppLocalizations.of(context), account),
            ),
          ),
      ],
      onChanged: (value) => context.read<TransactionsCubit>().setAccountFilter(
        value == null || value.isEmpty ? null : value,
      ),
    );
  }
}

class _DateRangeFilter extends StatelessWidget {
  const _DateRangeFilter({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasRange = filter.startDate != null || filter.endDate != null;
    final label = _rangeLabel(l10n, filter) ?? l10n.transactionDateRange;

    final presets = datePresets(
      DateTime.now(),
      firstWeekday: firstWeekdayForLanguage(l10n.localeName),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final (label, range) in [
              (l10n.datePresetThisWeek, presets.thisWeek),
              (l10n.datePresetThisMonth, presets.thisMonth),
              (l10n.datePresetLastMonth, presets.lastMonth),
            ])
              ChoiceChip(
                label: Text(label),
                selected:
                    filter.startDate == range.start &&
                    filter.endDate == range.end,
                onSelected: (selected) =>
                    context.read<TransactionsCubit>().setDateRange(
                      startDate: selected ? range.start : null,
                      endDate: selected ? range.end : null,
                    ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickRange(context),
                icon: const Icon(Icons.date_range_outlined),
                label: Text(label),
              ),
            ),
            if (hasRange) ...[
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                tooltip: l10n.commonClearDates,
                onPressed: () =>
                    context.read<TransactionsCubit>().setDateRange(),
                icon: const Icon(Icons.clear),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: filter.startDate == null || filter.endDate == null
          ? null
          : DateTimeRange(start: filter.startDate!, end: filter.endDate!),
    );
    if (selected == null || !context.mounted) {
      return;
    }
    context.read<TransactionsCubit>().setDateRange(
      startDate: selected.start,
      endDate: selected.end,
    );
  }
}

/// How many controls inside the panel are set; search has its own field.
int _panelFilterCount(TransactionFilter filter) => [
  filter.type,
  filter.categoryId,
  filter.accountId,
  filter.startDate ?? filter.endDate,
  filter.minAmount ?? filter.maxAmount,
  filter.hasPersonName,
  filter.hasNote,
].nonNulls.length;

/// What the filters found and what it adds up to.
class _FilterResultSummary extends StatelessWidget {
  const _FilterResultSummary({
    required this.transactions,
    required this.onClear,
  });

  final List<FinancialTransaction> transactions;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final totals = netTotals(transactions);
    final strong = Theme.of(context).textTheme.titleSmall;
    return Padding(
      key: const ValueKey('filter-result-summary'),
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.digits(l10n.historyResultCount(transactions.length)),
                  style: strong,
                ),
                if (!totals.expense.isZero)
                  MoneyText(
                    -totals.expense,
                    style: strong?.copyWith(color: colors.expense),
                  ),
                if (!totals.income.isZero)
                  MoneyText(
                    totals.income,
                    style: strong?.copyWith(color: colors.income),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            key: const ValueKey('clear-filters-button'),
            onPressed: onClear,
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: Text(l10n.transactionClearFilters),
          ),
        ],
      ),
    );
  }
}

String _amountText(Money? value) => value?.toInputString() ?? '';

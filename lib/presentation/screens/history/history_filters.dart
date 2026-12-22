part of 'history_screen.dart';

class _TransactionFilters extends StatefulWidget {
  const _TransactionFilters({required this.state});

  final TransactionsState state;

  @override
  State<_TransactionFilters> createState() => _TransactionFiltersState();
}

class _TransactionFiltersState extends State<_TransactionFilters> {
  late final TextEditingController _searchController;
  late final TextEditingController _minAmountController;
  late final TextEditingController _maxAmountController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.state.filter.query);
    _minAmountController = TextEditingController(
      text: _amountText(widget.state.filter.minAmount),
    );
    _maxAmountController = TextEditingController(
      text: _amountText(widget.state.filter.maxAmount),
    );
  }

  @override
  void didUpdateWidget(covariant _TransactionFilters oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow the filter only when it changed elsewhere (for example "clear
    // filters"). Rewriting the text on every rebuild dropped characters
    // typed during the search delay and turned "12." into "12".
    final old = oldWidget.state.filter;
    final filter = widget.state.filter;
    if (old.query != filter.query && filter.query != _searchController.text) {
      _searchController.text = filter.query;
    }
    if (old.minAmount != filter.minAmount &&
        filter.minAmount != Money.tryParse(_minAmountController.text)) {
      _minAmountController.text = _amountText(filter.minAmount);
    }
    if (old.maxAmount != filter.maxAmount &&
        filter.maxAmount != Money.tryParse(_maxAmountController.text)) {
      _maxAmountController.text = _amountText(filter.maxAmount);
    }
  }

  void _clearAll() {
    // Also drops text that has not reached the filter yet.
    _searchController.clear();
    _minAmountController.clear();
    _maxAmountController.clear();
    context.read<TransactionsCubit>().clearFilters();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = widget.state.filter;
    final panelFilters = _panelFilterCount(filter);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            TextField(
              key: const ValueKey('transaction-search-field'),
              controller: _searchController,
              decoration: InputDecoration(
                labelText: l10n.transactionSearchLabel,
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
              onChanged: (query) {
                final l10n = AppLocalizations.of(context);
                context.read<TransactionsCubit>()
                  ..setSearchLabels({
                    for (final category in widget.state.categories)
                      category.id: localizedCategoryName(l10n, category),
                    for (final balance
                        in context
                            .read<AccountsCubit>()
                            .state
                            .overview
                            .balances)
                      balance.account.id: localizedAccountName(
                        l10n,
                        balance.account,
                      ),
                  })
                  ..updateSearchQuery(query);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                panelFilters == 0
                    ? l10n.transactionFiltersTitle
                    : l10n.digits(l10n.historyFiltersActive(panelFilters)),
              ),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= AppBreakpoints.desktop;
                    final controls = [
                      _TypeFilter(filter: filter),
                      _CategoryFilter(
                        filter: filter,
                        categories: widget.state.categories,
                      ),
                      _WalletFilter(filter: filter),
                    ];
                    if (!wide) {
                      return Column(
                        children: [
                          for (final control in controls) ...[
                            control,
                            if (control != controls.last)
                              const SizedBox(height: AppSpacing.xs),
                          ],
                        ],
                      );
                    }
                    return Row(
                      children: [
                        for (final control in controls) ...[
                          Expanded(child: control),
                          if (control != controls.last)
                            const SizedBox(width: AppSpacing.xs),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.xs),
                _DateRangeFilter(filter: filter),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('transaction-min-amount-field'),
                        controller: _minAmountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.transactionMinAmount,
                        ),
                        onChanged: (_) => _setAmountRange(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('transaction-max-amount-field'),
                        controller: _maxAmountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.transactionMaxAmount,
                        ),
                        onChanged: (_) => _setAmountRange(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    FilterChip(
                      label: Text(l10n.transactionWithPersonName),
                      selected: filter.hasPersonName == true,
                      onSelected: (selected) => context
                          .read<TransactionsCubit>()
                          .setHasPersonName(selected ? true : null),
                    ),
                    FilterChip(
                      label: Text(l10n.transactionWithNotes),
                      selected: filter.hasNote == true,
                      onSelected: (selected) => context
                          .read<TransactionsCubit>()
                          .setHasNote(selected ? true : null),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
            ),
            if (filter.isActive)
              _FilterResultSummary(
                transactions: widget.state.filteredTransactions,
                onClear: _clearAll,
              ),
          ],
        ),
      ),
    );
  }

  void _setAmountRange(BuildContext context) {
    context.read<TransactionsCubit>().setAmountRange(
      minAmount: Money.tryParse(_minAmountController.text),
      maxAmount: Money.tryParse(_maxAmountController.text),
    );
  }
}

class _TypeFilter extends StatelessWidget {
  const _TypeFilter({required this.filter});

  final TransactionFilter filter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      key: ValueKey('transaction-type-filter-${filter.type?.name ?? 'all'}'),
      initialValue: filter.type?.name ?? '',
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.transactionTypeLabel),
      items: [
        DropdownMenuItem(value: '', child: Text(l10n.transactionAllTypes)),
        for (final type in TransactionType.values)
          DropdownMenuItem(
            value: type.name,
            child: Text(localizedTransactionType(l10n, type)),
          ),
      ],
      onChanged: (value) => context.read<TransactionsCubit>().setTypeFilter(
        _transactionTypeFromName(value),
      ),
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
    final label = hasRange
        ? [
            if (filter.startDate != null)
              formatShortDate(filter.startDate!, localeName: l10n.localeName),
            if (filter.endDate != null)
              formatShortDate(filter.endDate!, localeName: l10n.localeName),
          ].join(' - ')
        : l10n.transactionDateRange;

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
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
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

TransactionType? _transactionTypeFromName(String? value) {
  if (value == null || value.isEmpty) {
    return null;
  }
  for (final type in TransactionType.values) {
    if (type.name == value) {
      return type;
    }
  }
  return null;
}

String _amountText(Money? value) => value?.toInputString() ?? '';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_filter.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../cubits/transactions/transactions_state.dart';
import '../../models/transaction_day_group.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/categories/category_visual_registry.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/privacy/financial_privacy.dart';
import '../../widgets/transactions/add_transaction_sheet.dart';
import '../../widgets/transactions/receipt_widgets.dart';
import '../../widgets/transactions/transaction_formatters.dart';
import '../../widgets/transactions/transaction_list_tile.dart';
import 'activity_calendar.dart';
import 'movements_list.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

enum _ActivityView { list, calendar, transfers }

class _HistoryScreenState extends State<HistoryScreen> {
  _ActivityView _view = _ActivityView.list;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasMovements = context.select<AccountsCubit, bool>(
      (cubit) => cubit.state.movements.isNotEmpty,
    );

    return BlocBuilder<TransactionsCubit, TransactionsState>(
      builder: (context, state) {
        if (state.status == TransactionsStatus.loading) {
          return const LoadingSkeleton();
        }
        if (state.status == TransactionsStatus.failure &&
            !state.hasTransactions) {
          return LoadErrorView(
            title: l10n.transactionsLoadError,
            onRetry: context.read<TransactionsCubit>().load,
          );
        }
        if (!state.hasTransactions && !hasMovements) {
          return EmptyState(
            icon: Icons.receipt_long_outlined,
            title: l10n.historyEmptyTitle,
            body: '${l10n.historyEmptyBody}\n${l10n.historyStartHint}',
          );
        }

        // Transfers disappear when the last movement is deleted.
        final view = _view == _ActivityView.transfers && !hasMovements
            ? _ActivityView.list
            : _view;
        final categoriesById = {
          for (final category in state.categories) category.id: category,
        };
        final transactions = state.filteredTransactions;
        final groups = groupTransactionsByDay(
          transactions,
          localeName: l10n.localeName,
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final padding = responsivePagePadding(constraints);
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    AppSpacing.md,
                    padding.right,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      l10n.historyTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    0,
                    padding.right,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SegmentedButton<_ActivityView>(
                      key: const ValueKey('activity-kind-toggle'),
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: _ActivityView.list,
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: Text(l10n.activityTransactions),
                        ),
                        ButtonSegment(
                          value: _ActivityView.calendar,
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(l10n.activityCalendar),
                        ),
                        if (hasMovements)
                          ButtonSegment(
                            value: _ActivityView.transfers,
                            icon: const Icon(Icons.swap_horiz),
                            label: Text(l10n.activityTransfers),
                          ),
                      ],
                      selected: {view},
                      onSelectionChanged: (selection) =>
                          setState(() => _view = selection.first),
                    ),
                  ),
                ),
                if (view == _ActivityView.calendar)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      0,
                      padding.right,
                      padding.bottom,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: ActivityCalendar(
                        transactions: state.transactions,
                        categoriesById: categoriesById,
                        onTransactionTap: (transaction) =>
                            _showTransactionDetails(
                              context,
                              transaction,
                              categoriesById[transaction.categoryId],
                            ),
                      ),
                    ),
                  )
                else if (view == _ActivityView.transfers)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      0,
                      padding.right,
                      padding.bottom,
                    ),
                    sliver: const SliverToBoxAdapter(child: MovementsList()),
                  )
                else ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      0,
                      padding.right,
                      AppSpacing.sm,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _TransactionFilters(state: state),
                    ),
                  ),
                  if (transactions.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        padding.left,
                        AppSpacing.lg,
                        padding.right,
                        padding.bottom,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.manage_search_outlined,
                          title: l10n.transactionNoMatchesTitle,
                          body: l10n.transactionNoMatchesBody,
                        ),
                      ),
                    )
                  else ...[
                    for (final group in groups) ...[
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          padding.left,
                          AppSpacing.sm,
                          padding.right,
                          AppSpacing.xs,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Text(
                            group.dayLabel,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: padding.left),
                        sliver: SliverList.separated(
                          itemCount: group.transactions.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.xs),
                          itemBuilder: (context, index) {
                            final transaction = group.transactions[index];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                child: TransactionListTile(
                                  transaction: transaction,
                                  category:
                                      categoriesById[transaction.categoryId],
                                  onTap: () => _showTransactionDetails(
                                    context,
                                    transaction,
                                    categoriesById[transaction.categoryId],
                                  ),
                                  onDelete: () => unawaited(
                                    _deleteWithUndo(context, transaction),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    SliverToBoxAdapter(child: SizedBox(height: padding.bottom)),
                  ],
                ],
              ],
            );
          },
        );
      },
    );
  }
}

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
    if (widget.state.filter.query != _searchController.text) {
      _searchController.text = widget.state.filter.query;
    }
    final minText = _amountText(widget.state.filter.minAmount);
    if (minText != _minAmountController.text) {
      _minAmountController.text = minText;
    }
    final maxText = _amountText(widget.state.filter.maxAmount);
    if (maxText != _maxAmountController.text) {
      _maxAmountController.text = maxText;
    }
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
              title: Text(l10n.transactionFiltersTitle),
              children: [
                // Lives inside the panel: as the tile's trailing widget it
                // replaced the expand arrow and overflowed at large text.
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: context.read<TransactionsCubit>().clearFilters,
                    icon: const Icon(Icons.filter_alt_off_outlined),
                    label: Text(l10n.transactionClearFilters),
                  ),
                ),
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
              ],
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
    return DropdownButtonFormField<String>(
      key: ValueKey(
        'transaction-category-filter-${filter.categoryId ?? 'all'}',
      ),
      initialValue: filter.categoryId ?? '',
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
    return DropdownButtonFormField<String>(
      key: ValueKey(
        'transaction-wallet-filter-${filter.accountId ?? 'all'}',
      ),
      initialValue: filter.accountId ?? '',
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.transactionWalletLabel),
      items: [
        DropdownMenuItem(value: '', child: Text(l10n.transactionAllWallets)),
        for (final account in watchActiveAccounts(context))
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

    return Row(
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
            onPressed: () => context.read<TransactionsCubit>().setDateRange(),
            icon: const Icon(Icons.clear),
          ),
        ],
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

class _TransactionDetailsSheet extends StatelessWidget {
  const _TransactionDetailsSheet({
    required this.parentContext,
    required this.transaction,
    required this.category,
  });

  final BuildContext parentContext;
  final FinancialTransaction transaction;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categoryName = category == null
        ? l10n.unknownCategory
        : localizedCategoryName(l10n, category!);
    final obscureAmount = financialAmountsObscured(context);
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    final amountColor = transaction.balanceEffect.isNegative
        ? colors.expense
        : colors.income;
    final categoryColor = category == null
        ? Theme.of(context).colorScheme.primary
        : Color(category!.colorValue);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.transactionDetailsTitle,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.14),
                    borderRadius: AppRadii.card,
                  ),
                  child: SizedBox.square(
                    dimension: 52,
                    child: Icon(
                      category == null
                          ? Icons.category_outlined
                          : categoryIconFor(category!.iconKey),
                      color: categoryColor,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categoryName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        transaction.isRefund
                            ? l10n.transactionTypeRefund
                            : localizedTransactionType(l10n, transaction.type),
                        style: Theme.of(
                          context,
                        ).textTheme.labelLarge?.copyWith(color: amountColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              formatTransactionAmount(
                transaction,
                localeName: l10n.localeName,
                currencySymbol: l10n.currencySymbol,
                obscure: obscureAmount,
              ),
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: amountColor,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    _DetailRow(
                      label: l10n.transactionDateLabel,
                      value: formatDay(
                        transaction.date,
                        localeName: l10n.localeName,
                      ),
                    ),
                    if (transaction.accountId case final accountId?)
                      _DetailRow(
                        label: l10n.transactionWalletLabel,
                        value: accountNameFor(
                          l10n,
                          context.watch<AccountsCubit>().state,
                          accountId,
                        ),
                      ),
                    if (transaction.personName?.trim().isNotEmpty ?? false)
                      _DetailRow(
                        label: l10n.transactionPersonLabel,
                        value: transaction.personName!,
                      ),
                    if (transaction.note?.trim().isNotEmpty ?? false)
                      _DetailRow(
                        label: l10n.transactionNoteLabel,
                        value: transaction.note!,
                      ),
                    if (transaction.splitGroupId case final group?)
                      _SplitDetails(group: group),
                    if (transaction.receiptId case final receiptId?)
                      if (receiptServiceOf(context) case final receipts?)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: ReceiptThumbnail(
                              service: receipts,
                              receiptId: receiptId,
                              size: 96,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('transaction-duplicate-button'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    unawaited(
                      _showEditTransaction(
                        parentContext,
                        transaction,
                        asTemplate: true,
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(l10n.transactionDuplicate),
                ),
                if (transaction.type == TransactionType.expense &&
                    !transaction.isRefund)
                  OutlinedButton.icon(
                    key: const ValueKey('transaction-refund-button'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      unawaited(
                        _showEditTransaction(
                          parentContext,
                          transaction.copyWith(isRefund: true),
                          asTemplate: true,
                        ),
                      );
                    },
                    icon: const Icon(Icons.undo),
                    label: Text(l10n.transactionRecordRefund),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      unawaited(
                        _showEditTransaction(parentContext, transaction),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l10n.editTransactionTitle),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _confirmDelete(context, l10n),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.transactionDeleteTooltip),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppLocalizations localizations,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(localizations.transactionDeleteTooltip),
        content: Text(localizations.transactionDeleteConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(localizations.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(localizations.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    Navigator.of(context).pop();
    unawaited(_deleteWithUndo(parentContext, transaction));
  }
}

/// The parts of a split purchase and its total.
class _SplitDetails extends StatelessWidget {
  const _SplitDetails({required this.group});

  final String group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<TransactionsCubit>().state;
    final categories = {for (final c in state.categories) c.id: c};
    final parts = [
      for (final item in state.transactions)
        if (item.splitGroupId == group) item,
    ]..sort((a, b) => a.id.compareTo(b.id));
    return Padding(
      key: const ValueKey('split-details'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.splitDetailsTitle(parts.length),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final part in parts)
            _DetailRow(
              label: categories[part.categoryId] == null
                  ? l10n.unknownCategory
                  : localizedCategoryName(l10n, categories[part.categoryId]!),
              value: formatMoneyIn(context, part.amount),
            ),
          _DetailRow(
            label: l10n.splitTotal,
            value: formatMoneyIn(
              context,
              Money.sum(parts.map((p) => p.amount)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Deletes [transaction] and offers Undo in a snackbar.
Future<void> _deleteWithUndo(
  BuildContext context,
  FinancialTransaction transaction,
) async {
  final l10n = AppLocalizations.of(context);
  final cubit = context.read<TransactionsCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final deleted = await cubit.deleteWithParts(transaction.id);
  if (deleted.isEmpty) {
    return; // The failure snackbar is shown by MainShell.
  }
  unawaited(HapticFeedback.lightImpact());
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.transactionDeletedMessage),
        action: SnackBarAction(
          label: l10n.commonUndo,
          onPressed: () => unawaited(cubit.undoDeleteAll(deleted)),
        ),
      ),
    );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: Theme.of(context).textTheme.labelLarge),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

Future<void> _showTransactionDetails(
  BuildContext context,
  FinancialTransaction transaction,
  Category? category,
) {
  final cubit = context.read<TransactionsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => BlocProvider.value(
      value: cubit,
      child: _TransactionDetailsSheet(
        parentContext: context,
        transaction: transaction,
        category: category,
      ),
    ),
  );
}

/// Edits [transaction], or with [asTemplate] starts a new one from it.
Future<void> _showEditTransaction(
  BuildContext context,
  FinancialTransaction transaction, {
  bool asTemplate = false,
}) {
  final cubit = context.read<TransactionsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => BlocProvider.value(
      value: cubit,
      child: asTemplate
          ? AddTransactionSheet(template: transaction)
          : AddTransactionSheet(initialTransaction: transaction),
    ),
  );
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

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/account_movement.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/transactions/save_transaction.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../cubits/transactions/transactions_state.dart';
import '../accounts/account_failure_text.dart';
import '../accounts/account_visuals.dart';
import '../categories/category_localization.dart';
import '../categories/category_visual_registry.dart';
import 'receipt_widgets.dart';
import 'transaction_formatters.dart';

/// What the sheet records.
enum TransactionEntryMode { expense, income, transfer }

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    this.initialTransaction,
    this.initialMovement,
    this.initialMode = TransactionEntryMode.expense,
    this.initialAccountId,
    this.template,
    super.key,
  });

  final FinancialTransaction? initialTransaction;

  /// Pre-fills a new transaction from an existing one (duplicate, or a
  /// refund of an expense). Saved under a new ID, dated today.
  final FinancialTransaction? template;

  /// A transfer to edit.
  final AccountMovement? initialMovement;
  final TransactionEntryMode initialMode;

  /// Preselected account (e.g. when opened from an account's page).
  final String? initialAccountId;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _personController = TextEditingController();

  late TransactionEntryMode _mode = widget.initialMode;
  String? _categoryId;
  late String? _accountId = widget.initialAccountId;
  String? _toAccountId;
  DateTime _date = DateTime.now();
  var _isTransferSaving = false;
  var _isRefund = false;

  /// Only an edited transaction keeps its photo; a copy starts without one.
  late String? _receiptId = widget.initialTransaction?.receiptId;

  TransactionType get _type => _mode == TransactionEntryMode.income
      ? TransactionType.income
      : TransactionType.expense;

  bool get _isTransfer => _mode == TransactionEntryMode.transfer;

  bool get _isEditing =>
      widget.initialTransaction != null || widget.initialMovement != null;

  @override
  void initState() {
    super.initState();
    final movement = widget.initialMovement;
    if (movement != null) {
      _mode = TransactionEntryMode.transfer;
      _amountController.text = movement.amount.toInputString();
      _noteController.text = movement.note ?? '';
      _accountId = movement.fromAccountId;
      _toAccountId = movement.toAccountId;
      _date = movement.date;
      return;
    }
    final transaction = widget.initialTransaction ?? widget.template;
    if (transaction == null) {
      return;
    }
    _isRefund = transaction.isRefund;
    // Exact value: rounding here silently changed amounts on edit (AUDIT H-2).
    _amountController.text = transaction.amount.toInputString();
    _noteController.text = transaction.note ?? '';
    _personController.text = transaction.personName ?? '';
    _mode = transaction.type == TransactionType.income
        ? TransactionEntryMode.income
        : TransactionEntryMode.expense;
    _categoryId = transaction.categoryId;
    _accountId = transaction.accountId;
    // A copy is a new event: it happens today, not on the original's date.
    _date = widget.initialTransaction != null ? transaction.date : _today();
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _personController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TransactionsCubit, TransactionsState>(
      listenWhen: (previous, current) =>
          previous.failure != current.failure && current.failure != null,
      listener: (context, state) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              localizedTransactionFailure(l10n, state.failure!),
            ),
          ),
        );
      },
      builder: (context, state) {
        final l10n = AppLocalizations.of(context);
        final categories = state.categories
            .where(
              (category) =>
                  category.type == _type &&
                  (!category.isHidden ||
                      category.id == widget.initialTransaction?.categoryId),
            )
            .toList(growable: false);
        if (_categoryId == null && categories.isNotEmpty) {
          _categoryId = categories.first.id;
        }
        final selectedCategory = _selectedCategory(categories);
        final accounts = watchActiveAccounts(context);
        final receipts = _isTransfer ? null : receiptServiceOf(context);
        if (_accountId == null && accounts.isNotEmpty && !_isEditing) {
          _accountId = selectedCategory?.defaultAccountId ?? accounts.first.id;
        }
        final isSaving = state.isSaving || _isTransferSaving;

        return SafeArea(
          child: AnimatedPadding(
            duration: AppDurations.fast,
            curve: AppCurves.standard,
            padding: EdgeInsetsDirectional.only(
              start: AppSpacing.md,
              end: AppSpacing.md,
              top: AppSpacing.xs,
              bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.86,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isEditing
                                ? l10n.editTransactionTitle
                                : l10n.addTransactionTitle,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonTooltip,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SegmentedButton<TransactionEntryMode>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: TransactionEntryMode.expense,
                                  icon: const Icon(Icons.arrow_downward),
                                  label: Text(
                                    l10n.transactionTypeExpenseForm,
                                  ),
                                ),
                                ButtonSegment(
                                  value: TransactionEntryMode.income,
                                  icon: const Icon(Icons.arrow_upward),
                                  label: Text(l10n.transactionTypeIncomeForm),
                                ),
                                ButtonSegment(
                                  value: TransactionEntryMode.transfer,
                                  icon: const Icon(Icons.swap_horiz),
                                  label: Text(l10n.transferModeLabel),
                                ),
                              ],
                              selected: {_mode},
                              // Editing keeps the record's kind.
                              onSelectionChanged: _isEditing
                                  ? null
                                  : (selection) {
                                      setState(() {
                                        _mode = selection.first;
                                        _categoryId = null;
                                        _isRefund = false;
                                      });
                                    },
                            ),
                            if (_mode == TransactionEntryMode.expense)
                              SwitchListTile(
                                key: const ValueKey(
                                  'transaction-refund-switch',
                                ),
                                contentPadding: EdgeInsets.zero,
                                secondary: const Icon(Icons.undo),
                                title: Text(l10n.transactionRefundToggle),
                                subtitle: Text(l10n.transactionRefundHint),
                                value: _isRefund,
                                onChanged: (value) =>
                                    setState(() => _isRefund = value),
                              ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              key: const ValueKey('transaction_amount_field'),
                              controller: _amountController,
                              textDirection: TextDirection.ltr,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.payments_outlined),
                                suffixText: l10n.currencySymbol,
                                labelText: l10n.transactionAmountLabel,
                              ),
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                final amount = Money.tryParse(value);
                                if (amount == null || amount < Money.minInput) {
                                  return l10n.transactionAmountRequired;
                                }
                                return null;
                              },
                            ),
                            if (!_isTransfer) ...[
                              const SizedBox(height: AppSpacing.md),
                              DropdownButtonFormField<String>(
                                key: const ValueKey(
                                  'transaction_category_field',
                                ),
                                isExpanded: true,
                                initialValue:
                                    categories.any(
                                      (category) => category.id == _categoryId,
                                    )
                                    ? _categoryId
                                    : null,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(
                                    Icons.category_outlined,
                                  ),
                                  labelText: l10n.transactionCategoryLabel,
                                ),
                                items: [
                                  for (final category in categories)
                                    DropdownMenuItem(
                                      value: category.id,
                                      child: _CategoryOption(
                                        category: category,
                                      ),
                                    ),
                                ],
                                onChanged: (value) => setState(() {
                                  _categoryId = value;
                                  final suggested = _selectedCategory(
                                    categories,
                                  )?.defaultAccountId;
                                  if (suggested != null &&
                                      accounts.any((a) => a.id == suggested)) {
                                    _accountId = suggested;
                                  }
                                }),
                                validator: (value) => value == null
                                    ? l10n.transactionCategoryRequired
                                    : null,
                              ),
                            ],
                            if (!_isTransfer &&
                                selectedCategory?.behavior ==
                                    CategoryBehavior.personTransfer) ...[
                              const SizedBox(height: AppSpacing.md),
                              AnimatedSwitcher(
                                duration: AppDurations.standard,
                                child: TextFormField(
                                  key: const ValueKey(
                                    'transaction-person-field',
                                  ),
                                  controller: _personController,
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(
                                      Icons.person_outline,
                                    ),
                                    labelText: l10n.transactionPersonLabel,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            _AccountChoiceGroup(
                              fieldKey: const ValueKey(
                                'transaction-account-field',
                              ),
                              label: _isTransfer
                                  ? l10n.transferFromLabel
                                  : l10n.transactionWalletLabel,
                              accounts: accounts,
                              selectedId: _accountId,
                              onChanged: (value) =>
                                  setState(() => _accountId = value),
                            ),
                            if (_isTransfer) ...[
                              const SizedBox(height: AppSpacing.md),
                              _AccountChoiceGroup(
                                fieldKey: const ValueKey(
                                  'transfer-to-account-field',
                                ),
                                label: l10n.transferToLabel,
                                accounts: accounts,
                                selectedId: _toAccountId,
                                disabledId: _accountId,
                                onChanged: (value) =>
                                    setState(() => _toAccountId = value),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _noteController,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.notes_outlined),
                                labelText: l10n.transactionNoteLabel,
                              ),
                              maxLines: 2,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            OutlinedButton.icon(
                              onPressed: _pickDate,
                              icon: const Icon(Icons.calendar_month_outlined),
                              label: Text(
                                formatDay(
                                  _date,
                                  localeName: l10n.localeName,
                                ),
                              ),
                            ),
                            if (receipts != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              ReceiptField(
                                service: receipts,
                                receiptId: _receiptId,
                                onChanged: (id) =>
                                    setState(() => _receiptId = id),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton.icon(
                      key: const ValueKey('save_transaction_button'),
                      onPressed: isSaving ? null : _save,
                      icon: AnimatedSwitcher(
                        duration: AppDurations.fast,
                        child: isSaving
                            ? const SizedBox.square(
                                key: ValueKey('saving'),
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check, key: ValueKey('check')),
                      ),
                      label: Text(
                        _isEditing
                            ? l10n.updateTransaction
                            : l10n.saveTransaction,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Category? _selectedCategory(List<Category> categories) {
    for (final category in categories) {
      if (category.id == _categoryId) {
        return category;
      }
    }
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.isBefore(_earliestPickerDate)
          ? _date
          : _earliestPickerDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_isTransfer) {
      return _saveTransfer();
    }
    final saved = await context.read<TransactionsCubit>().save(
      SaveTransactionInput(
        id: widget.initialTransaction?.id,
        type: _type,
        amount: Money.tryParse(_amountController.text)!,
        categoryId: _categoryId!,
        date: _date,
        createdAt: widget.initialTransaction?.createdAt,
        note: _noteController.text,
        accountId: _accountId,
        personName: _personController.text,
        // Editing keeps the bill link; a copy is a new, unlinked entry.
        recurringId: widget.initialTransaction?.recurringId,
        isRefund: _type == TransactionType.expense && _isRefund,
        receiptId: _receiptId,
      ),
    );
    if (saved && mounted) {
      final l10n = AppLocalizations.of(context);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? l10n.transactionUpdatedMessage
                : l10n.transactionSavedMessage,
          ),
        ),
      );
    }
  }

  Future<void> _saveTransfer() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final from = _accountId;
    final to = _toAccountId;
    if (from == null || to == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.transferAccountsRequired)),
      );
      return;
    }
    final cubit = context.read<AccountsCubit>();
    setState(() => _isTransferSaving = true);
    final saved = await cubit.transfer(
      id: widget.initialMovement?.id,
      fromAccountId: from,
      toAccountId: to,
      amount: Money.tryParse(_amountController.text)!,
      date: _date,
      note: _noteController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() => _isTransferSaving = false);
    if (!saved) {
      final failure = cubit.state.failure ?? AccountsFailure.save;
      messenger.showSnackBar(
        SnackBar(content: Text(localizedAccountFailure(l10n, failure))),
      );
      return;
    }
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.transferSavedMessage)));
  }
}

/// User-facing text for a [TransactionsFailure].
String localizedTransactionFailure(
  AppLocalizations l10n,
  TransactionsFailure failure,
) {
  return switch (failure) {
    TransactionsFailure.load => l10n.transactionsLoadError,
    TransactionsFailure.save => l10n.transactionSaveFailed,
    TransactionsFailure.delete => l10n.transactionDeleteFailed,
    TransactionsFailure.invalidAmount => l10n.transactionAmountRequired,
    TransactionsFailure.missingCategory => l10n.transactionCategoryRequired,
    TransactionsFailure.unknownCategory =>
      l10n.transactionUnknownCategoryValidation,
    TransactionsFailure.categoryTypeMismatch =>
      l10n.transactionCategoryTypeValidation,
    TransactionsFailure.unknownAccount => l10n.unknownAccount,
  };
}

class _CategoryOption extends StatelessWidget {
  const _CategoryOption({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Row(
      children: [
        Icon(
          categoryIconFor(category.iconKey),
          color: Color(category.colorValue),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            localizedCategoryName(localizations, category),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _AccountChoiceGroup extends StatelessWidget {
  const _AccountChoiceGroup({
    required this.fieldKey,
    required this.label,
    required this.accounts,
    required this.selectedId,
    required this.onChanged,
    this.disabledId,
  });

  final Key fieldKey;
  final String label;
  final List<Account> accounts;
  final String? selectedId;
  final String? disabledId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      key: fieldKey,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
      ),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final account in accounts)
            ChoiceChip(
              avatar: Icon(
                accountIcon(account.iconKey),
                size: AppIconSizes.sm,
                color: Color(account.colorValue),
              ),
              label: Text(account.name),
              selected: selectedId == account.id,
              onSelected: account.id == disabledId
                  ? null
                  : (_) => onChanged(account.id),
            ),
        ],
      ),
    );
  }
}

final _earliestPickerDate = DateTime(2000);

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/fold_text.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/account_movement.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/transactions/frequent_categories.dart';
import '../../../domain/usecases/transactions/frequent_entries.dart';
import '../../../domain/usecases/transactions/quick_entry.dart';
import '../../../domain/usecases/transactions/save_split_transaction.dart';
import '../../../domain/usecases/transactions/save_transaction.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../cubits/transactions/transactions_state.dart';
import '../accounts/account_failure_text.dart';
import '../accounts/account_visuals.dart';
import '../categories/category_localization.dart';
import '../categories/category_picker.dart';
import '../feedback/app_snack.dart';
import '../feedback/inline_error.dart';
import '../forms/form_sheet.dart';
import '../layout/app_segmented_control.dart';
import '../layout/icon_badge.dart';
import '../money_text.dart';
import 'quick_entry_vocabulary.dart';
import 'receipt_widgets.dart';
import 'split_parts_editor.dart';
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

  /// Set once the user picks a category, so nothing replaces their choice.
  var _categoryChosen = false;

  /// The one-line entry, and the form as it was before it was typed.
  final _lineController = TextEditingController();
  _FormValues? _beforeLine;
  _FormValues? _afterLine;
  late String? _accountId = widget.initialAccountId;
  String? _toAccountId;
  DateTime _date = DateTime.now();
  var _isTransferSaving = false;
  var _isRefund = false;

  /// Shown inside the sheet: a snackbar would appear behind it.
  String? _error;

  /// Only an edited transaction keeps its photo; a copy starts without one.
  late String? _receiptId = widget.initialTransaction?.receiptId;

  /// Split across categories (DECISIONS D-043).
  var _isSplit = false;
  final List<SplitPartDraft> _parts = [];

  /// The split being edited, if any.
  String? get _splitGroup => widget.initialTransaction?.splitGroupId;

  /// A bill payment is found by its ID (DECISIONS D-030); splitting it
  /// would replace that ID and the bill would show as unpaid again.
  bool get _isBillPayment => widget.initialTransaction?.recurringId != null;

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
    final group = _splitGroup;
    if (group != null) {
      // Editing any part edits the whole purchase.
      final parts = [
        for (final item in context.read<TransactionsCubit>().state.transactions)
          if (item.splitGroupId == group) item,
      ]..sort((a, b) => a.id.compareTo(b.id));
      if (parts.length >= 2) {
        _isSplit = true;
        _amountController.text = Money.sum(
          parts.map((p) => p.amount),
        ).toInputString();
        _parts.addAll([
          for (final part in parts)
            SplitPartDraft(
              categoryId: part.categoryId,
              amount: part.amount.toInputString(),
            ),
        ]);
      }
    }
  }

  void _toggleSplit(bool split) {
    setState(() {
      _isSplit = split;
      if (split && _parts.isEmpty) {
        _isRefund = false;
        _parts.addAll([
          SplitPartDraft(
            categoryId: _categoryId,
            amount: _amountController.text,
          ),
          SplitPartDraft(),
        ]);
      }
    });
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
    _lineController.dispose();
    for (final part in _parts) {
      part.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TransactionsCubit, TransactionsState>(
      listenWhen: (previous, current) =>
          previous.failure != current.failure && current.failure != null,
      listener: (context, state) {
        final l10n = AppLocalizations.of(context);
        setState(
          () => _error = localizedTransactionFailure(l10n, state.failure!),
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
        final offered = _byUse(state, categories);
        if (_categoryId == null && offered.isNotEmpty) {
          _categoryId = offered.first.id;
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
              onChanged: () => UnsavedChanges.mark(context),
              // Each field validates after its own edit (and all fields on
              // save), so a fresh empty split row is not flagged early.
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
                          child: Semantics(
                            header: true,
                            child: Text(
                              _isEditing
                                  ? l10n.editTransactionTitle
                                  : l10n.addTransactionTitle,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                        ),
                        const SheetCloseButton(),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.md,
                          children: [
                            AppSegmentedControl<TransactionEntryMode>(
                              segments: [
                                AppSegment(
                                  value: TransactionEntryMode.expense,
                                  icon: Icons.arrow_upward,
                                  label: l10n.transactionTypeExpenseForm,
                                ),
                                AppSegment(
                                  value: TransactionEntryMode.income,
                                  icon: Icons.arrow_downward,
                                  label: l10n.transactionTypeIncomeForm,
                                ),
                                AppSegment(
                                  value: TransactionEntryMode.transfer,
                                  icon: Icons.swap_horiz,
                                  label: l10n.transferModeLabel,
                                ),
                              ],
                              selected: _mode,
                              // Editing keeps the record's kind.
                              onChanged: _isEditing
                                  ? null
                                  : (mode) => setState(() => _setMode(mode)),
                            ),
                            if (_offersLine)
                              _LineEntry(
                                controller: _lineController,
                                understood: _understoodLine(
                                  state.categories,
                                  accounts,
                                ),
                                repeats: _repeats(state),
                                onFocused: _rememberForm,
                                onChanged: (line) {
                                  UnsavedChanges.mark(context);
                                  setState(
                                    () => _applyLine(line, state, accounts),
                                  );
                                },
                                onRepeat: (entry) => setState(
                                  () => _applyRepeat(entry, accounts),
                                ),
                              ),
                            _AmountEntry(
                              controller: _amountController,
                              onChanged: _isSplit
                                  ? (_) => setState(() {})
                                  : null,
                            ),
                            if (!_isTransfer && _isSplit)
                              SplitPartsEditor(
                                parts: _parts,
                                categories: categories,
                                total: Money.tryParse(_amountController.text),
                                onChanged: () => setState(() {}),
                              ),
                            if (!_isTransfer && !_isSplit)
                              FormField<String>(
                                key: const ValueKey(
                                  'transaction_category_field',
                                ),
                                validator: (_) => _categoryId == null
                                    ? l10n.transactionCategoryRequired
                                    : null,
                                builder: (field) => CategoryPicker(
                                  categories: offered,
                                  selectedId: _categoryId,
                                  errorText: field.errorText,
                                  onSelected: (id) => setState(() {
                                    _categoryChosen = true;
                                    _selectCategory(id, categories, accounts);
                                  }),
                                ),
                              ),
                            if (!_isTransfer &&
                                !_isSplit &&
                                selectedCategory?.behavior ==
                                    CategoryBehavior.personTransfer)
                              TextFormField(
                                key: const ValueKey('transaction-person-field'),
                                controller: _personController,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.person_outline),
                                  labelText: l10n.transactionPersonLabel,
                                ),
                              ),
                            _AccountChoices(
                              key: const ValueKey('transaction-account-field'),
                              label: _isTransfer
                                  ? l10n.transferFromLabel
                                  : l10n.transactionWalletLabel,
                              accounts: accounts,
                              selectedId: _accountId,
                              onChanged: (value) =>
                                  setState(() => _accountId = value),
                            ),
                            if (_isTransfer)
                              _AccountChoices(
                                key: const ValueKey(
                                  'transfer-to-account-field',
                                ),
                                label: l10n.transferToLabel,
                                accounts: accounts,
                                selectedId: _toAccountId,
                                disabledId: _accountId,
                                onChanged: (value) =>
                                    setState(() => _toAccountId = value),
                              ),
                            _DateChoices(
                              date: _date,
                              onChanged: (date) => setState(() => _date = date),
                              onPick: _pickDate,
                            ),
                            TextFormField(
                              key: const ValueKey('transaction-note-field'),
                              controller: _noteController,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.notes_outlined),
                                labelText: l10n.transactionNoteLabel,
                              ),
                              minLines: 1,
                              maxLines: 3,
                              onChanged: (note) => setState(
                                () => _applyLearnedCategory(
                                  note,
                                  state,
                                  categories,
                                  accounts,
                                ),
                              ),
                            ),
                            if (receipts != null)
                              ReceiptField(
                                service: receipts,
                                receiptId: _receiptId,
                                onChanged: (id) =>
                                    setState(() => _receiptId = id),
                              ),
                            if (_mode == TransactionEntryMode.expense)
                              Card(
                                color: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainer,
                                child: Column(
                                  children: [
                                    SwitchListTile(
                                      key: const ValueKey(
                                        'transaction-split-switch',
                                      ),
                                      secondary: const Icon(Icons.call_split),
                                      title: Text(l10n.splitToggle),
                                      subtitle: Text(
                                        _isBillPayment
                                            ? l10n.splitBillPaymentHint
                                            : l10n.splitToggleHint,
                                      ),
                                      value: _isSplit,
                                      // An existing split stays a split;
                                      // delete it to record it as one
                                      // transaction. A bill payment stays one
                                      // transaction.
                                      onChanged:
                                          _splitGroup != null || _isBillPayment
                                          ? null
                                          : _toggleSplit,
                                    ),
                                    if (!_isSplit)
                                      SwitchListTile(
                                        key: const ValueKey(
                                          'transaction-refund-switch',
                                        ),
                                        secondary: const Icon(Icons.undo),
                                        title: Text(
                                          l10n.transactionRefundToggle,
                                        ),
                                        subtitle: Text(
                                          l10n.transactionRefundHint,
                                        ),
                                        value: _isRefund,
                                        onChanged: (value) =>
                                            setState(() => _isRefund = value),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    InlineError(_error),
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

  /// [categories] with the ones used most lately first.
  List<Category> _byUse(TransactionsState state, List<Category> categories) {
    final ids = _frequent[_type] ??= frequentCategoryIds(
      state.transactions,
      type: _type,
      now: DateTime.now(),
      limit: 8,
    );
    final byId = {for (final category in categories) category.id: category};
    final frequent = {for (final id in ids) ?byId[id]};
    return [
      ...frequent,
      for (final category in categories)
        if (!frequent.contains(category)) category,
    ];
  }

  /// Worked out once per sheet: tiles must not move under the finger.
  final _frequent = <TransactionType, List<String>>{};

  void _setMode(TransactionEntryMode mode) {
    _mode = mode;
    _categoryId = null;
    _categoryChosen = false;
    _isRefund = false;
    _isSplit = _isSplit && mode == TransactionEntryMode.expense;
  }

  void _selectCategory(
    String id,
    List<Category> categories,
    List<Account> accounts,
  ) {
    _categoryId = id;
    final suggested = _selectedCategory(categories)?.defaultAccountId;
    if (suggested != null && accounts.any((a) => a.id == suggested)) {
      _accountId = suggested;
    }
  }

  // One-line entry ----------------------------------------------------------

  bool get _offersLine =>
      !_isEditing && widget.template == null && !_isTransfer && !_isSplit;

  /// Entries of the chosen type that the user keeps recording; only before
  /// anything is filled in.
  List<FinancialTransaction> _repeats(TransactionsState state) {
    if (_lineController.text.isNotEmpty || _amountController.text.isNotEmpty) {
      return const [];
    }
    final known = {
      for (final category in state.categories)
        if (!category.isHidden) category.id,
    };
    return [
      for (final entry in frequentEntries(
        state.transactions.where((entry) => entry.type == _type),
        now: DateTime.now(),
      ))
        if (known.contains(entry.categoryId)) entry,
    ];
  }

  void _applyRepeat(FinancialTransaction entry, List<Account> accounts) {
    _mode = entry.type == TransactionType.income
        ? TransactionEntryMode.income
        : TransactionEntryMode.expense;
    _amountController.text = entry.amount.toInputString();
    _noteController.text = entry.note ?? '';
    _categoryId = entry.categoryId;
    _categoryChosen = true;
    if (accounts.any((account) => account.id == entry.accountId)) {
      _accountId = entry.accountId;
    }
  }

  _FormValues get _formValues => (
    mode: _mode,
    amount: _amountController.text,
    categoryId: _categoryId,
    categoryChosen: _categoryChosen,
    accountId: _accountId,
    date: _date,
    note: _noteController.text,
  );

  /// What the user filled in without the line. Coming back to a line that
  /// was typed earlier, that is what they changed by hand since.
  void _rememberForm() {
    final now = _formValues;
    final before = _beforeLine;
    final after = _afterLine;
    if (before == null || after == null || _lineController.text.isEmpty) {
      _beforeLine = now;
      return;
    }
    T own<T>(T current, T fromLine, T earlier) =>
        current == fromLine ? earlier : current;
    _beforeLine = (
      mode: own(now.mode, after.mode, before.mode),
      amount: own(now.amount, after.amount, before.amount),
      categoryId: own(now.categoryId, after.categoryId, before.categoryId),
      categoryChosen: own(
        now.categoryChosen,
        after.categoryChosen,
        before.categoryChosen,
      ),
      accountId: own(now.accountId, after.accountId, before.accountId),
      date: own(now.date, after.date, before.date),
      note: own(now.note, after.note, before.note),
    );
  }

  /// Shows what [line] says in the form. Fields it does not mention go back
  /// to what they were, so correcting the line never leaves an old value.
  void _applyLine(
    String line,
    TransactionsState state,
    List<Account> accounts,
  ) {
    if (_beforeLine == null) {
      _rememberForm();
    }
    final before = _beforeLine!;
    final l10n = AppLocalizations.of(context);
    final entry = parseQuickEntry(
      line,
      vocabulary: _vocabulary ??= quickEntryVocabularyOf(
        l10n,
        categories: state.categories,
        accounts: accounts,
        transactions: state.transactions,
      ),
      now: DateTime.now(),
    );
    _mode = switch (entry.type) {
      TransactionType.income => TransactionEntryMode.income,
      TransactionType.expense => TransactionEntryMode.expense,
      null => before.mode,
    };
    _amountController.text = entry.amount?.toInputString() ?? before.amount;
    _noteController.text = entry.note ?? before.note;
    _date = entry.date ?? before.date;
    final category = state.categories
        .where((category) => category.id == entry.categoryId)
        .firstOrNull;
    _categoryId =
        category?.id ?? (_mode == before.mode ? before.categoryId : null);
    _categoryChosen = category != null || before.categoryChosen;
    _accountId =
        entry.accountId ??
        accounts
            .where((account) => account.id == category?.defaultAccountId)
            .firstOrNull
            ?.id ??
        before.accountId;
    _afterLine = _formValues;
  }

  /// What the typed line filled in, once it holds an amount: the keyboard
  /// covers the fields below it on a phone.
  String? _understoodLine(List<Category> categories, List<Account> accounts) {
    final amount = Money.tryParse(_amountController.text);
    if (_lineController.text.trim().isEmpty || amount == null) {
      return null;
    }
    final l10n = AppLocalizations.of(context);
    final category = categories
        .where((category) => category.id == _categoryId)
        .firstOrNull;
    final account = accounts
        .where((account) => account.id == _accountId)
        .firstOrNull;
    return l10n.details([
      formatMoney(
        amount,
        localeName: l10n.localeName,
        currencySymbol: l10n.currencySymbol,
      ),
      if (category != null) localizedCategoryName(l10n, category),
      if (account != null) localizedAccountName(l10n, account),
      _dayName(l10n, _date),
    ]);
  }

  QuickEntryVocabulary? _vocabulary;

  /// The category last used with the same note, unless the user chose one.
  void _applyLearnedCategory(
    String note,
    TransactionsState state,
    List<Category> categories,
    List<Account> accounts,
  ) {
    if (_categoryChosen || _isEditing || _isTransfer || _isSplit) {
      return;
    }
    final learned = _learned ??= learnedCategories(state.transactions);
    final id = learned[foldText(note).trim()];
    if (id != null && categories.any((category) => category.id == id)) {
      _selectCategory(id, categories, accounts);
    }
  }

  Map<String, String>? _learned;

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
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) {
      AppFeedback.instance.play(FeedbackCue.error);
      return;
    }
    if (_isTransfer) {
      return _saveTransfer();
    }
    if (_isSplit) {
      return _saveSplit();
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
      showAppSnack(
        context,
        _isEditing
            ? l10n.transactionUpdatedMessage
            : l10n.transactionSavedMessage,
        cue: FeedbackCue.success,
      );
    }
  }

  Future<void> _saveSplit() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final total = Money.tryParse(_amountController.text)!;
    final parts = [
      for (final part in _parts)
        SplitPart(categoryId: part.categoryId!, amount: part.parsedAmount!),
    ];
    if (Money.sum(parts.map((p) => p.amount)) != total) {
      setState(() => _error = l10n.splitMustMatch);
      return;
    }
    final cubit = context.read<TransactionsCubit>();
    final original = widget.initialTransaction;
    final saved = await cubit.saveSplit(
      SaveSplitInput(
        parts: parts,
        date: _date,
        groupId: _splitGroup,
        accountId: _accountId,
        note: _noteController.text,
        receiptId: _receiptId,
        createdAt: original?.createdAt,
        // Splitting an existing single transaction replaces it in the same
        // operation, so a failure never leaves it counted twice.
        replacesId: original != null && !original.isSplit ? original.id : null,
      ),
    );
    if (!saved || !mounted) {
      return;
    }
    Navigator.of(context).pop();
    showAppSnackOn(
      messenger,
      l10n,
      _isEditing
          ? l10n.transactionUpdatedMessage
          : l10n.transactionSavedMessage,
      cue: FeedbackCue.success,
    );
  }

  Future<void> _saveTransfer() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final from = _accountId;
    final to = _toAccountId;
    if (from == null || to == null) {
      setState(() => _error = l10n.transferAccountsRequired);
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
    final failure = cubit.state.failure ?? AccountsFailure.save;
    setState(() {
      _isTransferSaving = false;
      _error = saved ? null : localizedAccountFailure(l10n, failure);
    });
    if (!saved) {
      return;
    }
    Navigator.of(context).pop();
    showAppSnackOn(
      messenger,
      l10n,
      l10n.transferSavedMessage,
      cue: FeedbackCue.success,
    );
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

/// The form's values before the one-line entry changed them.
typedef _FormValues = ({
  TransactionEntryMode mode,
  String amount,
  String? categoryId,
  bool categoryChosen,
  String? accountId,
  DateTime date,
  String note,
});

/// The amount in large digits: the one thing every entry needs.
class _AmountEntry extends StatelessWidget {
  const _AmountEntry({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return TextFormField(
      key: const ValueKey('transaction_amount_field'),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: controller,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      style: theme.textTheme.displaySmall,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: l10n.transactionAmountLabel,
        hintText: l10n.digits('0'),
        suffixText: l10n.currencySymbol,
        suffixStyle: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      textInputAction: TextInputAction.done,
      onChanged: onChanged,
      validator: (value) {
        final amount = Money.tryParse(value);
        return amount == null || amount < Money.minInput
            ? l10n.transactionAmountRequired
            : null;
      },
    );
  }
}

/// "coffee 45 cash yesterday" in one field, and the entries recorded often.
class _LineEntry extends StatelessWidget {
  const _LineEntry({
    required this.controller,
    required this.understood,
    required this.repeats,
    required this.onFocused,
    required this.onChanged,
    required this.onRepeat,
  });

  final TextEditingController controller;
  final String? understood;
  final List<FinancialTransaction> repeats;
  final VoidCallback onFocused;
  final ValueChanged<String> onChanged;
  final ValueChanged<FinancialTransaction> onRepeat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Focus(
          skipTraversal: true,
          onFocusChange: (focused) {
            if (focused) {
              onFocused();
            }
          },
          child: TextField(
            key: const ValueKey('quick-entry-field'),
            controller: controller,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.auto_awesome_outlined),
              labelText: l10n.quickEntryLabel,
              hintText: l10n.quickEntryHint,
              helperText: understood,
              helperMaxLines: 2,
            ),
            onChanged: onChanged,
          ),
        ),
        if (repeats.isNotEmpty)
          Wrap(
            spacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.repeatEntriesLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              for (final entry in repeats)
                ActionChip(
                  key: ValueKey('repeat-entry-${entry.id}'),
                  avatar: const Icon(Icons.replay, size: AppIconSizes.sm),
                  label: Text(
                    l10n.details([
                      entry.note!,
                      formatMoneyIn(context, entry.amount),
                    ]),
                  ),
                  onPressed: () {
                    AppFeedback.instance.play(FeedbackCue.selection);
                    onRepeat(entry);
                  },
                ),
            ],
          ),
      ],
    );
  }
}

String _dayName(AppLocalizations l10n, DateTime date) {
  final now = DateTime.now();
  return switch (date) {
    _ when DateUtils.isSameDay(date, now) => l10n.relativeToday,
    _
        when DateUtils.isSameDay(
          date,
          DateTime(now.year, now.month, now.day - 1),
        ) =>
      l10n.relativeYesterday,
    _ => formatDay(date, localeName: l10n.localeName),
  };
}

/// Today, yesterday, or any day from the calendar.
class _DateChoices extends StatelessWidget {
  const _DateChoices({
    required this.date,
    required this.onChanged,
    required this.onPick,
  });

  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final isToday = DateUtils.isSameDay(date, today);
    final isYesterday = DateUtils.isSameDay(date, yesterday);
    final other = !isToday && !isYesterday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.transactionDateLabel,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              key: const ValueKey('transaction-date-today'),
              label: Text(l10n.relativeToday),
              selected: isToday,
              onSelected: (_) => onChanged(today),
            ),
            ChoiceChip(
              key: const ValueKey('transaction-date-yesterday'),
              label: Text(l10n.relativeYesterday),
              selected: isYesterday,
              onSelected: (_) => onChanged(yesterday),
            ),
            ChoiceChip(
              key: const ValueKey('transaction-date-pick'),
              avatar: const Icon(
                Icons.calendar_month_outlined,
                size: AppIconSizes.sm,
              ),
              label: Text(
                other
                    ? formatDay(date, localeName: l10n.localeName)
                    : l10n.transactionOtherDay,
              ),
              selected: other,
              onSelected: (_) => onPick(),
            ),
          ],
        ),
      ],
    );
  }
}

class _AccountChoices extends StatelessWidget {
  const _AccountChoices({
    required this.label,
    required this.accounts,
    required this.selectedId,
    required this.onChanged,
    this.disabledId,
    super.key,
  });

  final String label;
  final List<Account> accounts;
  final String? selectedId;
  final String? disabledId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final account in accounts)
              ChoiceChip(
                avatar: Icon(
                  accountIcon(account.iconKey),
                  size: AppIconSizes.sm,
                  color: readableOn(context, Color(account.colorValue)),
                ),
                label: Text(localizedAccountName(l10n, account)),
                selected: selectedId == account.id,
                onSelected: account.id == disabledId
                    ? null
                    : (_) => onChanged(account.id),
              ),
          ],
        ),
      ],
    );
  }
}

final _earliestPickerDate = DateTime(2000);

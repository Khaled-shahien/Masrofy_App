part of 'budgets_screen.dart';

Future<void> _showBudgetEditor(
  BuildContext context,
  BudgetsState state, {
  Budget? budget,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => BlocProvider.value(
      value: context.read<BudgetsCubit>(),
      child: _BudgetEditorSheet(state: state, budget: budget),
    ),
  );
}

List<Category> _editorCategories(BudgetsState state, Budget? budget) {
  return state.categories
      .where(
        (category) => !category.isHidden || category.id == budget?.categoryId,
      )
      .toList(growable: false);
}

class _BudgetEditorSheet extends StatefulWidget {
  const _BudgetEditorSheet({
    required this.state,
    this.budget,
  });

  final BudgetsState state;
  final Budget? budget;

  @override
  State<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends State<_BudgetEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  String? _categoryId;
  late BudgetCadence _cadence = widget.budget?.cadence ?? BudgetCadence.monthly;
  late DateTimeRange? _range = _initialRange();
  var _rangeMissing = false;
  var _saving = false;
  String? _error;

  DateTimeRange? _initialRange() {
    final budget = widget.budget;
    if (budget?.cadence == BudgetCadence.custom) {
      return DateTimeRange(start: budget!.startDate!, end: budget.endDate!);
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _categoryId = widget.budget?.categoryId;
    _amountController = TextEditingController(
      text: widget.budget?.amount.toInputString() ?? '',
    );
    _noteController = TextEditingController(text: widget.budget?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final categories = _editorCategories(widget.state, widget.budget);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            key: const ValueKey('budget-editor-sheet'),
            shrinkWrap: true,
            children: [
              Text(
                widget.budget == null
                    ? localizations.addBudget
                    : localizations.editBudget,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              SegmentedButton<BudgetCadence>(
                key: const ValueKey('budget-cadence-field'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: BudgetCadence.monthly,
                    label: Text(localizations.budgetCadenceMonthly),
                  ),
                  ButtonSegment(
                    value: BudgetCadence.weekly,
                    label: Text(localizations.budgetCadenceWeekly),
                  ),
                  ButtonSegment(
                    value: BudgetCadence.custom,
                    label: Text(localizations.budgetCadenceCustom),
                  ),
                ],
                selected: {_cadence},
                // Editing keeps the budget's kind; its history depends on it.
                onSelectionChanged: widget.budget != null
                    ? null
                    : (selection) => setState(() => _cadence = selection.first),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                switch (_cadence) {
                  BudgetCadence.monthly =>
                    localizations.budgetCadenceMonthlyHint,
                  BudgetCadence.weekly => localizations.budgetCadenceWeeklyHint,
                  BudgetCadence.custom => localizations.budgetCadenceCustomHint,
                },
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_cadence == BudgetCadence.custom) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const ValueKey('budget-dates-button'),
                  onPressed: _pickRange,
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text(
                    _range == null
                        ? localizations.budgetPickDates
                        : _rangeText(localizations, _range!.start, _range!.end),
                  ),
                ),
                if (_rangeMissing)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(
                      localizations.budgetDatesRequired,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (categories.isEmpty)
                Text(localizations.budgetNoExpenseCategories)
              else
                DropdownButtonFormField<String>(
                  key: const ValueKey('budget-category-field'),
                  // A long name must not push past a narrow screen.
                  isExpanded: true,
                  initialValue: _categoryId,
                  decoration: InputDecoration(
                    labelText: localizations.budgetCategoryLabel,
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: [
                    for (final category in categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(
                          localizedCategoryName(
                            localizations,
                            category,
                          ),
                        ),
                      ),
                  ],
                  validator: (value) => value == null
                      ? localizations.budgetCategoryRequired
                      : null,
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                key: const ValueKey('budget-amount-field'),
                controller: _amountController,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: localizations.budgetAmountLabel,
                  prefixIcon: const Icon(Icons.payments_outlined),
                  suffixText: localizations.currencySymbol,
                ),
                validator: (value) {
                  final amount = Money.tryParse(value);
                  if (amount == null || amount < Money.minInput) {
                    return localizations.budgetAmountRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                key: const ValueKey('budget-note-field'),
                controller: _noteController,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: localizations.budgetNoteLabel,
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              InlineError(_error),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(localizations.commonCancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('budget-editor-save'),
                      onPressed: categories.isEmpty || _saving ? null : _save,
                      child: Text(localizations.commonSave),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() {
        _range = picked;
        _rangeMissing = false;
      });
    }
  }

  Future<void> _save() async {
    final validForm = _formKey.currentState!.validate();
    if (_cadence == BudgetCadence.custom && _range == null) {
      setState(() => _rangeMissing = true);
      return;
    }
    if (!validForm) {
      return;
    }
    final categoryId = _categoryId;
    final amount = Money.tryParse(_amountController.text);
    if (categoryId == null || amount == null) {
      return;
    }

    final localizations = AppLocalizations.of(context);
    final cubit = context.read<BudgetsCubit>();
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = await cubit.save(
      id: widget.budget?.id,
      categoryId: categoryId,
      amount: amount,
      note: _noteController.text,
      cadence: _cadence,
      startDate: switch (_cadence) {
        BudgetCadence.monthly => null,
        BudgetCadence.weekly => widget.budget?.startDate ?? cubit.referenceDay,
        BudgetCadence.custom => _range!.start,
      },
      endDate: _cadence == BudgetCadence.custom ? _range!.end : null,
    );
    if (!mounted) {
      return;
    }
    if (!saved) {
      setState(() {
        _saving = false;
        _error = _failureMessage(localizations, cubit.state.failure);
      });
      return;
    }
    Navigator.of(context).pop();
    showAppSnack(
      context,
      localizations.budgetSavedMessage,
      cue: FeedbackCue.success,
    );
  }
}

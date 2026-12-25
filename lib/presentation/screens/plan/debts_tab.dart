import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/plan/debts_cubit.dart';
import '../../cubits/plan/plan_failure.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/feedback/inline_error.dart';
import '../../widgets/forms/plan_form_fields.dart';
import '../../widgets/layout/app_segmented_control.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/progress_bar.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_formatters.dart';
import 'circle_sheets.dart';

/// People-based debts: who owes the user and whom the user owes.
class DebtsTab extends StatelessWidget {
  const DebtsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DebtsCubit, DebtsState>(
      builder: (context, state) {
        switch (state.status) {
          case PlanStatus.loading:
            return const LoadingSkeleton();
          case PlanStatus.failure:
            return LoadErrorView(
              title: l10n.debtsLoadError,
              onRetry: context.read<DebtsCubit>().load,
            );
          case PlanStatus.ready:
            break;
        }
        if (state.debts.isEmpty) {
          return EmptyState(
            icon: Icons.handshake_outlined,
            title: l10n.debtsEmptyTitle,
            body: l10n.debtsEmptyBody,
            action: const _AddButtons(),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: responsivePagePadding(constraints),
            children: [
              _DebtTotals(state: state),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.debtsExplanation,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              const _AddButtons(),
              const SizedBox(height: AppSpacing.sm),
              for (final debt in state.open) ...[
                _tile(debt),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (state.settled.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.debtsSettledSection,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final debt in state.settled) ...[
                  _tile(debt),
                  const SizedBox(height: AppSpacing.xs),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

Widget _tile(Debt debt) =>
    debt.circle == null ? _DebtTile(debt: debt) : CircleTile(debt: debt);

class _AddButtons extends StatelessWidget {
  const _AddButtons();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        FilledButton.tonalIcon(
          key: const ValueKey('debts-add-button'),
          onPressed: () => _showDebtEditor(context),
          icon: const Icon(Icons.add),
          label: Text(l10n.addDebt),
        ),
        OutlinedButton.icon(
          key: const ValueKey('circles-add-button'),
          onPressed: () => showCircleEditor(context),
          icon: const Icon(Icons.groups_outlined),
          label: Text(l10n.addCircle),
        ),
      ],
    );
  }
}

class _DebtTotals extends StatelessWidget {
  const _DebtTotals({required this.state});

  final DebtsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    Widget cell(String label, Money value, Color color, IconData icon) =>
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: color, size: AppIconSizes.sm),
                      const SizedBox(width: AppSpacing.xxs),
                      Expanded(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: MoneyText(
                      value,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return Row(
      children: [
        cell(
          l10n.debtsOwedToMeTotal,
          state.owedToMe,
          colors.income,
          Icons.call_received,
        ),
        const SizedBox(width: AppSpacing.xs),
        cell(l10n.debtsIOweTotal, state.iOwe, colors.expense, Icons.call_made),
      ],
    );
  }
}

class _DebtTile extends StatelessWidget {
  const _DebtTile({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    final owedToMe = debt.direction == DebtDirection.owedToMe;
    final due = debt.dueDate;
    final overdue = !debt.isSettled && due != null && isBeforeToday(due);
    final progress = debt.repaid.ratioTo(debt.principal).clamp(0.0, 1.0);
    return Card(
      child: InkWell(
        onTap: () => _showDebtDetails(context, debt.id),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: owedToMe ? Icons.call_received : Icons.call_made,
                    color: owedToMe ? colors.income : colors.expense,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          debt.personName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          owedToMe
                              ? l10n.debtDirectionOwedToMe
                              : l10n.debtDirectionIOwe,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (debt.isSettled)
                    StatusChip(
                      label: l10n.debtSettled,
                      icon: Icons.check_circle_outline,
                      color: colors.success,
                    )
                  else
                    Text(
                      l10n.debtRemaining(
                        formatMoneyIn(context, debt.remaining),
                      ),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                ],
              ),
              if (!debt.isSettled) ...[
                const SizedBox(height: AppSpacing.sm),
                ProgressBar(
                  value: progress,
                  color: Theme.of(context).colorScheme.primary,
                ),
                if (due != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  overdue
                      ? StatusChip(
                          label: l10n.details([
                            l10n.debtOverdue,
                            formatShortDate(due, localeName: l10n.localeName),
                          ]),
                          icon: Icons.error_outline,
                          color: colors.danger,
                        )
                      : Text(
                          l10n.debtDueOn(
                            formatShortDate(due, localeName: l10n.localeName),
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showDebtEditor(BuildContext context, {Debt? debt}) {
  final cubit = context.read<DebtsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _DebtEditorSheet(debt: debt),
    ),
  );
}

Future<void> _showDebtDetails(BuildContext context, String debtId) {
  final cubit = context.read<DebtsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _DebtDetailsSheet(debtId: debtId),
    ),
  );
}

class _DebtEditorSheet extends StatefulWidget {
  const _DebtEditorSheet({this.debt});

  /// When set, only details (person, due date, note) are edited.
  final Debt? debt;

  @override
  State<_DebtEditorSheet> createState() => _DebtEditorSheetState();
}

class _DebtEditorSheetState extends State<_DebtEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _personController = TextEditingController(
    text: widget.debt?.personName,
  );
  final _amountController = TextEditingController();
  late final _noteController = TextEditingController(text: widget.debt?.note);
  DebtDirection _direction = DebtDirection.owedToMe;
  String? _accountId;
  DateTime _date = DateTime.now();
  late DateTime? _dueDate = widget.debt?.dueDate;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.debt != null;

  @override
  void dispose() {
    _personController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accounts = watchActiveAccounts(context);
    return FormSheetScaffold(
      formKey: _formKey,
      error: _error,
      title: _isEditing ? l10n.commonEdit : l10n.addDebt,
      action: FilledButton.icon(
        key: const ValueKey('debt-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(l10n.commonSave),
      ),
      children: [
        if (!_isEditing)
          AppSegmentedControl<DebtDirection>(
            segments: [
              AppSegment(
                value: DebtDirection.owedToMe,
                icon: Icons.call_received,
                label: l10n.debtDirectionOwedToMe,
              ),
              AppSegment(
                value: DebtDirection.iOwe,
                icon: Icons.call_made,
                label: l10n.debtDirectionIOwe,
              ),
            ],
            selected: _direction,
            onChanged: (direction) => setState(() => _direction = direction),
          ),
        TextFormField(
          key: const ValueKey('debt-person-field'),
          controller: _personController,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l10n.debtPersonLabel,
            prefixIcon: const Icon(Icons.person_outline),
          ),
          validator: (v) =>
              (v?.trim().isEmpty ?? true) ? l10n.debtPersonRequired : null,
        ),
        if (!_isEditing) ...[
          AmountField(
            fieldKey: const ValueKey('debt-amount-field'),
            controller: _amountController,
            label: l10n.debtAmountLabel,
          ),
          OptionalAccountField(
            accounts: accounts,
            value: _accountId,
            onChanged: (id) => setState(() => _accountId = id),
            label: l10n.debtAccountLabel,
            noneLabel: l10n.debtNoAccount,
          ),
          DateField(
            label: l10n.commonDateLabel,
            value: _date,
            onChanged: (d) => setState(() => _date = d),
          ),
        ],
        DateField(
          label: l10n.debtDueDateLabel,
          value: _dueDate,
          emptyLabel: l10n.debtNoDueDate,
          onChanged: (d) => setState(() => _dueDate = d),
          onCleared: () => setState(() => _dueDate = null),
        ),
        TextFormField(
          controller: _noteController,
          maxLength: 120,
          decoration: InputDecoration(labelText: l10n.debtNoteLabel),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DebtsCubit>();
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final debt = widget.debt;
    final ok = debt == null
        ? await cubit.create(
            personName: _personController.text,
            direction: _direction,
            amount: Money.tryParse(_amountController.text)!,
            date: _date,
            accountId: _accountId,
            dueDate: _dueDate,
            note: _noteController.text,
          )
        : await cubit.updateDetails(
            debtId: debt.id,
            personName: _personController.text,
            dueDate: _dueDate,
            note: _noteController.text,
          );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      navigator.pop();
      showAppSnack(context, l10n.debtSavedMessage, cue: FeedbackCue.success);
    } else {
      setState(
        () => _error = localizedPlanFailure(
          l10n,
          cubit.state.failure ?? PlanFailure.save,
        ),
      );
    }
  }
}

class _DebtDetailsSheet extends StatefulWidget {
  const _DebtDetailsSheet({required this.debtId});

  final String debtId;

  @override
  State<_DebtDetailsSheet> createState() => _DebtDetailsSheetState();
}

class _DebtDetailsSheetState extends State<_DebtDetailsSheet> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final debt = context.select<DebtsCubit, Debt?>(
      (cubit) => cubit.state.byId(widget.debtId),
    );
    if (debt == null) {
      return const SizedBox(height: 120);
    }
    final accounts = context.watch<AccountsCubit>().state;
    final entries = debt.entries.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Row(
              children: [
                Expanded(child: SheetTitle(debt.personName)),
                IconButton(
                  tooltip: l10n.commonEdit,
                  onPressed: () => _showDebtEditor(context, debt: debt),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: l10n.commonDelete,
                  onPressed: () => _delete(context, debt),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            InlineError(_error),
            Text(
              debt.isSettled
                  ? l10n.debtSettled
                  : l10n.debtRemaining(formatMoneyIn(context, debt.remaining)),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (debt.note case final note?) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(note),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (!debt.isSettled)
                  FilledButton.icon(
                    key: const ValueKey('debt-repay-button'),
                    onPressed: () =>
                        _showEntrySheet(context, debt, DebtEntryKind.repayment),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(l10n.debtRecordRepayment),
                  ),
                OutlinedButton.icon(
                  onPressed: () =>
                      _showEntrySheet(context, debt, DebtEntryKind.principal),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.debtAddMore),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.debtHistoryTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final entry in entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  entry.kind == DebtEntryKind.repayment
                      ? Icons.payments_outlined
                      : Icons.handshake_outlined,
                ),
                title: Text(_entryLabel(l10n, debt, entry)),
                subtitle: Text(
                  l10n.details([
                    formatShortDate(
                      entry.date,
                      localeName: l10n.localeName,
                    ),
                    if (entry.accountId case final id?)
                      accountNameFor(l10n, accounts, id),
                    ?entry.note,
                  ]),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MoneyText(entry.amount),
                    IconButton(
                      key: ValueKey('debt-entry-delete-${entry.id}'),
                      tooltip: l10n.commonDelete,
                      onPressed: () => _deleteEntry(debt, entry),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteEntry(Debt debt, DebtEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DebtsCubit>();
    final confirmed = await confirmDelete(
      context,
      title: _entryLabel(l10n, debt, entry),
      body: l10n.debtEntryDeleteConfirmBody,
    );
    if (!confirmed) {
      return;
    }
    final ok = await cubit.deleteEntry(debt.id, entry.id);
    if (!mounted) {
      return;
    }
    if (ok) {
      AppFeedback.instance.play(FeedbackCue.removal);
    }
    setState(
      () => _error = ok
          ? null
          : localizedPlanFailure(l10n, cubit.state.failure ?? PlanFailure.save),
    );
  }

  Future<void> _delete(BuildContext context, Debt debt) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DebtsCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(
      context,
      title: debt.personName,
      body: l10n.debtDeleteConfirmBody,
    )) {
      return;
    }
    final removed = await cubit.delete(debt.id);
    if (removed == null) {
      if (mounted) {
        setState(() => _error = l10n.commonDeleteFailed);
      }
      return;
    }
    if (mounted) {
      navigator.pop();
    }
    showAppSnackOn(
      messenger,
      l10n,
      l10n.debtDeletedMessage,
      cue: FeedbackCue.removal,
      onUndo: () => cubit.restore(removed),
    );
  }

  Future<void> _showEntrySheet(
    BuildContext context,
    Debt debt,
    DebtEntryKind kind,
  ) {
    final cubit = context.read<DebtsCubit>();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _DebtEntrySheet(debt: debt, kind: kind),
      ),
    );
  }
}

String _entryLabel(AppLocalizations l10n, Debt debt, DebtEntry entry) {
  if (entry.kind == DebtEntryKind.repayment) {
    return l10n.debtEntryRepayment;
  }
  return debt.direction == DebtDirection.owedToMe
      ? l10n.debtEntryLent
      : l10n.debtEntryBorrowed;
}

class _DebtEntrySheet extends StatefulWidget {
  const _DebtEntrySheet({required this.debt, required this.kind});

  final Debt debt;
  final DebtEntryKind kind;

  @override
  State<_DebtEntrySheet> createState() => _DebtEntrySheetState();
}

class _DebtEntrySheetState extends State<_DebtEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  late final _amountController = TextEditingController(
    text: widget.kind == DebtEntryKind.repayment
        ? widget.debt.remaining.toInputString()
        : '',
  );
  final _noteController = TextEditingController();
  String? _accountId;
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Default to the account the money originally moved through.
    for (final entry in widget.debt.entries) {
      _accountId ??= entry.accountId;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isRepayment = widget.kind == DebtEntryKind.repayment;
    return FormSheetScaffold(
      formKey: _formKey,
      error: _error,
      title: isRepayment ? l10n.debtRecordRepayment : l10n.debtAddMore,
      action: FilledButton.icon(
        key: const ValueKey('debt-entry-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(l10n.commonSave),
      ),
      children: [
        AmountField(
          fieldKey: const ValueKey('debt-entry-amount-field'),
          controller: _amountController,
          label: l10n.debtAmountLabel,
          autofocus: true,
          validator: (amount) => isRepayment && amount > widget.debt.remaining
              ? l10n.debtRepaymentTooHigh(
                  formatMoneyIn(context, widget.debt.remaining),
                )
              : null,
        ),
        OptionalAccountField(
          accounts: watchActiveAccounts(context),
          value: _accountId,
          onChanged: (id) => setState(() => _accountId = id),
          label: l10n.debtAccountLabel,
          noneLabel: l10n.debtNoAccount,
        ),
        DateField(
          label: l10n.commonDateLabel,
          value: _date,
          onChanged: (d) => setState(() => _date = d),
        ),
        TextFormField(
          controller: _noteController,
          maxLength: 120,
          decoration: InputDecoration(labelText: l10n.debtNoteLabel),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DebtsCubit>();
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final amount = Money.tryParse(_amountController.text)!;
    final ok = await cubit.addEntry(
      debtId: widget.debt.id,
      kind: widget.kind,
      amount: amount,
      date: _date,
      accountId: _accountId,
      note: _noteController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      final settled =
          widget.kind == DebtEntryKind.repayment &&
          amount == widget.debt.remaining;
      navigator.pop();
      showAppSnack(
        context,
        settled
            ? l10n.debtSettledCelebration(widget.debt.personName)
            : l10n.debtSavedMessage,
        cue: settled ? FeedbackCue.celebration : FeedbackCue.success,
      );
    } else {
      setState(
        () => _error = localizedPlanFailure(
          l10n,
          cubit.state.failure ?? PlanFailure.save,
        ),
      );
    }
  }
}

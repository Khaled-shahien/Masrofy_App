import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/recurring_payment.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/recurring/recurring_service.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/plan/bills_cubit.dart';
import '../../cubits/plan/plan_failure.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/forms/plan_form_fields.dart';
import '../../widgets/layout/app_segmented_control.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/trailing_slot.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_formatters.dart';

/// Bills, subscriptions, installments and regular income.
class BillsTab extends StatelessWidget {
  const BillsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<BillsCubit, BillsState>(
      builder: (context, state) {
        switch (state.status) {
          case PlanStatus.loading:
            return const LoadingSkeleton();
          case PlanStatus.failure:
            return LoadErrorView(
              title: l10n.billsLoadError,
              onRetry: context.read<BillsCubit>().load,
            );
          case PlanStatus.ready:
            break;
        }
        if (state.bills.isEmpty) {
          return EmptyState(
            icon: Icons.event_repeat,
            title: l10n.billsEmptyTitle,
            body: l10n.billsEmptyBody,
            action: FilledButton.icon(
              key: const ValueKey('bills-add-button'),
              onPressed: () => showBillEditor(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.addBill),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: responsivePagePadding(constraints),
            children: [
              Text(
                l10n.billsExplanation,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonalIcon(
                  key: const ValueKey('bills-add-button'),
                  onPressed: () => showBillEditor(context),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addBill),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final bill in state.active) ...[
                BillCard(bill: bill),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (state.inactive.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.billsInactiveSection,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final bill in state.inactive) ...[
                  BillCard(bill: bill),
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

/// Localized "due" text and chip for a bill.
({String label, IconData icon, Color color}) billStatusVisual(
  BuildContext context,
  BillView bill,
) {
  final l10n = AppLocalizations.of(context);
  final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
  final days = bill.daysUntilDue ?? 0;
  return switch (bill.status) {
    BillStatus.overdue => (
      label: l10n.digits(l10n.billOverdueBy(-days)),
      icon: Icons.error_outline,
      color: colors.danger,
    ),
    BillStatus.dueToday => (
      label: l10n.billDueToday,
      icon: Icons.today,
      color: colors.warning,
    ),
    BillStatus.dueSoon => (
      label: l10n.digits(l10n.billDueIn(days)),
      icon: Icons.schedule,
      color: colors.info,
    ),
    BillStatus.upcoming => (
      label: formatShortDate(bill.nextDue!, localeName: l10n.localeName),
      icon: Icons.event,
      color: colors.subtleText,
    ),
    BillStatus.paused => (
      label: l10n.billPaused,
      icon: Icons.pause_circle_outline,
      color: colors.subtleText,
    ),
    BillStatus.finished => (
      label: l10n.billFinished,
      icon: Icons.check_circle_outline,
      color: colors.success,
    ),
  };
}

class BillCard extends StatelessWidget {
  const BillCard({required this.bill, this.compact = false, super.key});

  final BillView bill;

  /// Dashboard variant: a row of a grouped card with one action.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final rule = bill.rule;
    final visual = billStatusVisual(context, bill);
    final isIncome = rule.type == TransactionType.income;
    final payLabel = isIncome ? l10n.billMarkReceived : l10n.billMarkPaid;
    final header = Row(
      children: [
        IconBadge(icon: visual.icon, color: visual.color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rule.title, style: textTheme.titleMedium),
              Text(
                l10n.details([
                  visual.label,
                  if (!compact && bill.paidCount > 0)
                    l10n.digits(l10n.billPaidCount(bill.paidCount)),
                ]),
                style: textTheme.bodySmall?.copyWith(
                  color: readableOn(context, visual.color),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        TrailingSlot(
          child: MoneyText(
            rule.amount,
            textAlign: TextAlign.end,
            style: textTheme.titleMedium?.copyWith(
              color: isIncome ? context.appColors.income : null,
            ),
          ),
        ),
        if (compact && bill.isActive)
          IconButton(
            key: ValueKey('bill-pay-${rule.id}'),
            tooltip: payLabel,
            onPressed: () => _showPaySheet(context, bill),
            icon: const Icon(Icons.check_circle_outline),
          )
        else if (!compact)
          PopupMenuButton<_BillAction>(
            onSelected: (action) => _onAction(context, action),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _BillAction.edit,
                child: Text(l10n.commonEdit),
              ),
              if (bill.nextDue != null)
                PopupMenuItem(
                  value: _BillAction.pause,
                  child: Text(
                    rule.isPaused ? l10n.billResume : l10n.billPause,
                  ),
                ),
              PopupMenuItem(
                value: _BillAction.delete,
                child: Text(l10n.commonDelete),
              ),
            ],
          ),
      ],
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.sm,
          top: AppSpacing.xs,
          bottom: AppSpacing.xs,
          end: AppSpacing.xxs,
        ),
        child: header,
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.sm,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
          end: AppSpacing.xxs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            if (bill.isActive)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: 44 + AppSpacing.sm,
                  top: AppSpacing.xs,
                ),
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    FilledButton.tonalIcon(
                      key: ValueKey('bill-pay-${rule.id}'),
                      onPressed: () => _showPaySheet(context, bill),
                      icon: const Icon(Icons.check),
                      label: Text(payLabel),
                    ),
                    TextButton(
                      onPressed: () => _skip(context),
                      child: Text(l10n.billSkip),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _skip(BuildContext context) async {
    final ok = await context.read<BillsCubit>().skip(
      bill.rule.id,
      bill.nextDue!,
    );
    if (!context.mounted) {
      return;
    }
    if (ok) {
      showAppSnack(
        context,
        AppLocalizations.of(context).billSkippedMessage,
        cue: FeedbackCue.success,
      );
    } else {
      _showFailure(context);
    }
  }

  Future<void> _onAction(BuildContext context, _BillAction action) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BillsCubit>();
    switch (action) {
      case _BillAction.edit:
        await showBillEditor(context, rule: bill.rule);
      case _BillAction.pause:
        final ok = await cubit.setPaused(
          bill.rule.id,
          paused: !bill.rule.isPaused,
        );
        if (!ok && context.mounted) {
          _showFailure(context);
        }
      case _BillAction.delete:
        final messenger = ScaffoldMessenger.of(context);
        if (!await confirmDelete(
          context,
          title: bill.rule.title,
          body: l10n.billDeleteConfirmBody,
        )) {
          return;
        }
        final removed = await cubit.delete(bill.rule.id);
        if (removed == null) {
          showAppSnackOn(
            messenger,
            l10n,
            l10n.commonDeleteFailed,
            cue: FeedbackCue.error,
          );
        } else {
          showAppSnackOn(
            messenger,
            l10n,
            l10n.billDeletedMessage,
            cue: FeedbackCue.removal,
            onUndo: () => cubit.restore(removed),
          );
        }
    }
  }

  void _showFailure(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showAppSnack(
      context,
      localizedPlanFailure(
        l10n,
        context.read<BillsCubit>().state.failure ?? PlanFailure.save,
      ),
      cue: FeedbackCue.error,
    );
  }

  Future<void> _showPaySheet(BuildContext context, BillView bill) {
    final cubit = context.read<BillsCubit>();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _PayBillSheet(bill: bill),
      ),
    );
  }
}

enum _BillAction { edit, pause, delete }

Future<void> showBillEditor(BuildContext context, {RecurringPayment? rule}) {
  final cubit = context.read<BillsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _BillEditorSheet(rule: rule),
    ),
  );
}

class _PayBillSheet extends StatefulWidget {
  const _PayBillSheet({required this.bill});

  final BillView bill;

  @override
  State<_PayBillSheet> createState() => _PayBillSheetState();
}

class _PayBillSheetState extends State<_PayBillSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _amountController = TextEditingController(
    text: widget.bill.rule.amount.toInputString(),
  );
  late String? _accountId = widget.bill.rule.accountId;
  DateTime _paidOn = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rule = widget.bill.rule;
    return FormSheetScaffold(
      formKey: _formKey,
      error: _error,
      title: l10n.billPayTitle(rule.title),
      action: FilledButton.icon(
        key: const ValueKey('bill-pay-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(
          rule.type == TransactionType.income
              ? l10n.billMarkReceived
              : l10n.billMarkPaid,
        ),
      ),
      children: [
        AmountField(
          fieldKey: const ValueKey('bill-pay-amount-field'),
          controller: _amountController,
          label: l10n.debtAmountLabel,
        ),
        OptionalAccountField(
          accounts: watchActiveAccounts(context),
          value: _accountId,
          onChanged: (id) => setState(() => _accountId = id),
          label: l10n.transactionWalletLabel,
          noneLabel: l10n.debtNoAccount,
        ),
        DateField(
          label: l10n.commonDateLabel,
          value: _paidOn,
          onChanged: (d) => setState(() => _paidOn = d),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BillsCubit>();
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await cubit.markPaid(
      ruleId: widget.bill.rule.id,
      dueDate: widget.bill.nextDue!,
      amount: Money.tryParse(_amountController.text)!,
      paidOn: _paidOn,
      accountId: _accountId,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      navigator.pop();
      showAppSnack(context, l10n.billPaidMessage, cue: FeedbackCue.success);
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

class _BillEditorSheet extends StatefulWidget {
  const _BillEditorSheet({this.rule});

  final RecurringPayment? rule;

  @override
  State<_BillEditorSheet> createState() => _BillEditorSheetState();
}

class _BillEditorSheetState extends State<_BillEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.rule?.title);
  late final _amountController = TextEditingController(
    text: widget.rule?.amount.toInputString(),
  );
  late final _limitController = TextEditingController(
    text: widget.rule?.occurrenceLimit?.toString(),
  );
  late TransactionType _type = widget.rule?.type ?? TransactionType.expense;
  late String? _categoryId = widget.rule?.categoryId;
  late String? _accountId = widget.rule?.accountId;
  late RecurrenceFrequency _frequency =
      widget.rule?.frequency ?? RecurrenceFrequency.monthly;
  late DateTime _startDate = widget.rule?.startDate ?? DateTime.now();
  late bool _variable = widget.rule?.isVariableAmount ?? false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = context
        .select<TransactionsCubit, List<Category>>(
          (cubit) => cubit.state.categories,
        )
        .where(
          (c) => c.type == _type && (!c.isHidden || c.id == _categoryId),
        )
        .toList(growable: false);
    if (!categories.any((c) => c.id == _categoryId)) {
      _categoryId = categories.isEmpty ? null : categories.first.id;
    }
    return FormSheetScaffold(
      formKey: _formKey,
      error: _error,
      title: widget.rule == null ? l10n.addBill : l10n.editBill,
      action: FilledButton.icon(
        key: const ValueKey('bill-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(l10n.commonSave),
      ),
      children: [
        AppSegmentedControl<TransactionType>(
          segments: [
            AppSegment(
              value: TransactionType.expense,
              icon: Icons.arrow_upward,
              label: l10n.transactionTypeExpenseForm,
            ),
            AppSegment(
              value: TransactionType.income,
              icon: Icons.arrow_downward,
              label: l10n.transactionTypeIncomeForm,
            ),
          ],
          selected: _type,
          onChanged: (type) => setState(() {
            _type = type;
            _categoryId = null;
          }),
        ),
        TextFormField(
          key: const ValueKey('bill-title-field'),
          controller: _titleController,
          maxLength: 60,
          decoration: InputDecoration(labelText: l10n.billTitleLabel),
          validator: (v) =>
              (v?.trim().isEmpty ?? true) ? l10n.billTitleRequired : null,
        ),
        AmountField(
          fieldKey: const ValueKey('bill-amount-field'),
          controller: _amountController,
          label: l10n.billAmountLabel,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _variable,
          onChanged: (v) => setState(() => _variable = v),
          title: Text(l10n.billVariableAmount),
        ),
        DropdownButtonFormField<String>(
          key: const ValueKey('bill-category-field'),
          initialValue: _categoryId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.transactionCategoryLabel,
            prefixIcon: const Icon(Icons.category_outlined),
          ),
          items: [
            for (final category in categories)
              DropdownMenuItem(
                value: category.id,
                child: Text(localizedCategoryName(l10n, category)),
              ),
          ],
          onChanged: (id) => setState(() => _categoryId = id),
          validator: (v) => v == null ? l10n.transactionCategoryRequired : null,
        ),
        OptionalAccountField(
          accounts: watchActiveAccounts(context),
          value: _accountId,
          onChanged: (id) => setState(() => _accountId = id),
          label: l10n.transactionWalletLabel,
          noneLabel: l10n.debtNoAccount,
        ),
        DropdownButtonFormField<RecurrenceFrequency>(
          initialValue: _frequency,
          decoration: InputDecoration(
            labelText: l10n.billFrequencyLabel,
            prefixIcon: const Icon(Icons.repeat),
          ),
          items: [
            DropdownMenuItem(
              value: RecurrenceFrequency.weekly,
              child: Text(l10n.billFrequencyWeekly),
            ),
            DropdownMenuItem(
              value: RecurrenceFrequency.monthly,
              child: Text(l10n.billFrequencyMonthly),
            ),
            DropdownMenuItem(
              value: RecurrenceFrequency.yearly,
              child: Text(l10n.billFrequencyYearly),
            ),
          ],
          onChanged: (v) => setState(() => _frequency = v ?? _frequency),
        ),
        DateField(
          label: l10n.billFirstDueLabel,
          value: _startDate,
          onChanged: (d) => setState(() => _startDate = d),
        ),
        TextFormField(
          controller: _limitController,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: l10n.billOccurrenceLimitLabel,
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return null;
            }
            final n = int.tryParse(v.trim());
            return n == null || n < 1 || n > RecurringService.maxOccurrenceLimit
                ? l10n.billOccurrenceLimitInvalid
                : null;
          },
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BillsCubit>();
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final limitText = _limitController.text.trim();
    final ok = await cubit.save(
      id: widget.rule?.id,
      title: _titleController.text,
      type: _type,
      amount: Money.tryParse(_amountController.text)!,
      categoryId: _categoryId!,
      frequency: _frequency,
      startDate: _startDate,
      isVariableAmount: _variable,
      accountId: _accountId,
      occurrenceLimit: limitText.isEmpty ? null : int.parse(limitText),
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      navigator.pop();
      showAppSnack(context, l10n.billSavedMessage, cue: FeedbackCue.success);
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

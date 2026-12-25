import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/entities/recurring_payment.dart';
import '../../../domain/usecases/debts/circle_schedule.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/plan/debts_cubit.dart';
import '../../cubits/plan/plan_failure.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/feedback/inline_error.dart';
import '../../widgets/forms/form_sheet.dart';
import '../../widgets/forms/plan_form_fields.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/progress_bar.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_formatters.dart';

/// A money circle in the debts list.
class CircleTile extends StatelessWidget {
  const CircleTile({required this.debt, super.key});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final circle = debt.circle!;
    final next = _nextTurnDate(debt);
    return Card(
      child: InkWell(
        onTap: () => showCircleDetails(context, debt.id),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: AppSpacing.sm,
                children: [
                  IconBadge(
                    icon: Icons.groups_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(debt.personName, style: textTheme.titleMedium),
                        Text(
                          _payoutLine(context, debt),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (debt.isSettled)
                    StatusChip(
                      label: l10n.circleFinished,
                      icon: Icons.check_circle_outline,
                      color: colors.success,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ProgressBar(
                value: debt.turnsPaid / circle.turnCount,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xxs,
                children: [
                  Text(
                    l10n.digits(
                      l10n.circleProgress(debt.turnsPaid, circle.turnCount),
                    ),
                    style: textTheme.bodySmall,
                  ),
                  if (next != null)
                    isBeforeToday(next)
                        ? StatusChip(
                            label: l10n.circleTurnLate(
                              formatShortDate(
                                next,
                                localeName: l10n.localeName,
                              ),
                            ),
                            icon: Icons.error_outline,
                            color: colors.danger,
                          )
                        : Text(
                            l10n.circleNextTurn(
                              formatShortDate(
                                next,
                                localeName: l10n.localeName,
                              ),
                            ),
                            style: textTheme.bodySmall,
                          ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

DateTime? _nextTurnDate(Debt debt) {
  final circle = debt.circle!;
  return debt.turnsPaid < circle.turnCount
      ? circleTurnDate(circle, debt.turnsPaid + 1)
      : null;
}

/// When the pot comes, or that it came.
String _payoutLine(BuildContext context, Debt debt) {
  final l10n = AppLocalizations.of(context);
  final circle = debt.circle!;
  final amount = formatMoneyIn(context, circle.payout);
  return debt.isPayoutReceived
      ? l10n.circleCollected(amount)
      : l10n.circlePayoutOn(
          amount,
          formatShortDate(
            circleTurnDate(circle, circle.myTurn),
            localeName: l10n.localeName,
          ),
        );
}

Future<void> showCircleEditor(BuildContext context, {Debt? debt}) =>
    _showForm(context, _CircleEditorSheet(debt: debt));

Future<void> showCircleDetails(BuildContext context, String debtId) =>
    _showSheet(context, _CircleDetailsSheet(debtId: debtId));

Future<void> _showSheet(BuildContext context, Widget sheet) {
  final cubit = context.read<DebtsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(value: cubit, child: sheet),
  );
}

Future<void> _showForm(BuildContext context, Widget sheet) {
  final cubit = context.read<DebtsCubit>();
  return showFormSheet<void>(
    context: context,
    builder: (_) => BlocProvider.value(value: cubit, child: sheet),
  );
}

class _CircleEditorSheet extends StatefulWidget {
  const _CircleEditorSheet({this.debt});

  /// When set, only the name, the user's turn and the note can change: the
  /// amount and the number of turns are what the group agreed on.
  final Debt? debt;

  @override
  State<_CircleEditorSheet> createState() => _CircleEditorSheetState();
}

class _CircleEditorSheetState extends State<_CircleEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.debt?.personName);
  late final _note = TextEditingController(text: widget.debt?.note);
  final _amount = TextEditingController();
  late int _turns = widget.debt?.circle?.turnCount ?? 10;
  late int _myTurn = widget.debt?.circle?.myTurn ?? 1;
  var _paid = 0;
  var _frequency = RecurrenceFrequency.monthly;
  DateTime? _pickedStart;
  var _saving = false;
  String? _error;

  bool get _isEditing => widget.debt != null;

  /// Until the user picks a day, the turn after the paid ones is due today.
  DateTime get _start =>
      _pickedStart ??
      circleStartDate(
        next: DateTime.now(),
        turnsPaid: _paid,
        frequency: _frequency,
      );

  @override
  void initState() {
    super.initState();
    _amount.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  MoneyCircle? get _circle {
    final installment = Money.tryParse(_amount.text);
    return installment == null || !installment.isPositive
        ? null
        : MoneyCircle(
            installment: installment,
            turnCount: _turns,
            myTurn: _myTurn,
            startDate: DateTime(_start.year, _start.month, _start.day),
            frequency: _frequency,
          );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final circle = _circle;
    return FormSheetScaffold(
      formKey: _formKey,
      error: _error,
      title: _isEditing ? l10n.commonEdit : l10n.addCircle,
      action: FilledButton.icon(
        key: const ValueKey('circle-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(l10n.commonSave),
      ),
      children: [
        if (!_isEditing)
          Text(
            l10n.circleExplanation,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        TextFormField(
          key: const ValueKey('circle-name-field'),
          controller: _name,
          maxLength: 60,
          decoration: InputDecoration(
            labelText: l10n.circleNameLabel,
            prefixIcon: const Icon(Icons.groups_outlined),
          ),
          validator: (value) =>
              (value?.trim().isEmpty ?? true) ? l10n.circleNameRequired : null,
        ),
        if (!_isEditing) ...[
          AmountField(
            fieldKey: const ValueKey('circle-amount-field'),
            controller: _amount,
            label: l10n.circleInstallmentLabel,
          ),
          _NumberField(
            key: const ValueKey('circle-turns-field'),
            label: l10n.circleTurnCountLabel,
            icon: Icons.format_list_numbered,
            from: MoneyCircle.minTurns,
            to: MoneyCircle.maxTurns,
            value: _turns,
            onChanged: (value) => setState(() {
              _turns = value;
              _myTurn = math.min(_myTurn, value);
              _paid = math.min(_paid, value);
            }),
          ),
        ],
        _NumberField(
          key: const ValueKey('circle-my-turn-field'),
          label: l10n.circleMyTurnLabel,
          icon: Icons.star_outline,
          from: 1,
          to: _turns,
          value: _myTurn,
          onChanged: (value) => setState(() => _myTurn = value),
        ),
        if (!_isEditing) ...[
          DropdownButtonFormField<RecurrenceFrequency>(
            initialValue: _frequency,
            isExpanded: true,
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
            ],
            onChanged: (value) => setState(() => _frequency = value!),
          ),
          _NumberField(
            key: const ValueKey('circle-paid-field'),
            label: l10n.circleTurnsPaidLabel,
            helper: l10n.circleTurnsPaidHint,
            icon: Icons.done_all,
            from: 0,
            to: _turns,
            value: _paid,
            onChanged: (value) => setState(() => _paid = value),
          ),
          DateField(
            label: l10n.circleStartLabel,
            value: _start,
            onChanged: (date) => setState(() => _pickedStart = date),
          ),
          if (circle != null)
            Text(
              l10n.circlePayoutOn(
                formatMoneyIn(context, circle.payout),
                formatShortDate(
                  circleTurnDate(circle, circle.myTurn),
                  localeName: l10n.localeName,
                ),
              ),
              key: const ValueKey('circle-payout-preview'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
        ],
        TextFormField(
          controller: _note,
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
        ? await cubit.createCircle(
            name: _name.text,
            circle: _circle!,
            turnsPaid: _paid,
            note: _note.text,
          )
        : await cubit.updateCircle(
            debtId: debt.id,
            name: _name.text,
            myTurn: _myTurn,
            note: _note.text,
          );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      navigator.pop();
      showAppSnack(context, l10n.circleSavedMessage, cue: FeedbackCue.success);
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

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.icon,
    required this.from,
    required this.to,
    required this.value,
    required this.onChanged,
    this.helper,
    super.key,
  });

  final String label;
  final IconData icon;
  final int from;
  final int to;
  final int value;
  final ValueChanged<int> onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<int>(
      // A new range is a new field: the old choice may be outside it.
      key: ValueKey(to),
      initialValue: value,
      isExpanded: true,
      menuMaxHeight: 360,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 3,
        prefixIcon: Icon(icon),
      ),
      items: [
        for (var number = from; number <= to; number++)
          DropdownMenuItem(value: number, child: Text(l10n.digits('$number'))),
      ],
      onChanged: (value) => onChanged(value!),
    );
  }
}

class _CircleDetailsSheet extends StatefulWidget {
  const _CircleDetailsSheet({required this.debtId});

  final String debtId;

  @override
  State<_CircleDetailsSheet> createState() => _CircleDetailsSheetState();
}

class _CircleDetailsSheetState extends State<_CircleDetailsSheet> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final debt = context.select<DebtsCubit, Debt?>(
      (cubit) => cubit.state.byId(widget.debtId),
    );
    final circle = debt?.circle;
    if (debt == null || circle == null) {
      return const SizedBox(height: 120);
    }
    final accounts = context.watch<AccountsCubit>().state;
    final entries = debt.entries.reversed.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final canPay = debt.turnsPaid < circle.turnCount;
    final net = debt.net;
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
                  onPressed: () => showCircleEditor(context, debt: debt),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: l10n.commonDelete,
                  onPressed: () => _delete(debt),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            InlineError(_error),
            Text(
              debt.isSettled
                  ? l10n.circleFinished
                  : net.isNegative
                  ? l10n.circleYouOwe(formatMoneyIn(context, net.abs()))
                  : l10n.circleHoldsYours(formatMoneyIn(context, net)),
              style: textTheme.titleLarge,
            ),
            Text(_payoutLine(context, debt), style: textTheme.bodyMedium),
            if (debt.note case final note?) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(note),
            ],
            const SizedBox(height: AppSpacing.md),
            _Turns(debt: debt, circle: circle),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (canPay)
                  FilledButton.icon(
                    key: const ValueKey('circle-pay-button'),
                    onPressed: () => _openEntry(debt, DebtEntryKind.principal),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(
                      l10n.digits(l10n.circlePayTurn(debt.turnsPaid + 1)),
                    ),
                  ),
                if (!debt.isPayoutReceived)
                  OutlinedButton.icon(
                    key: const ValueKey('circle-collect-button'),
                    onPressed: () => _openEntry(debt, DebtEntryKind.repayment),
                    icon: const Icon(Icons.savings_outlined),
                    label: Text(l10n.circleCollect),
                  ),
              ],
            ),
            if (entries.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(l10n.debtHistoryTitle, style: textTheme.titleMedium),
            ],
            for (final entry in entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  entry.kind == DebtEntryKind.principal
                      ? Icons.payments_outlined
                      : Icons.savings_outlined,
                ),
                title: Text(circleEntryLabel(l10n, entry)),
                subtitle: Text(
                  l10n.details([
                    formatShortDate(entry.date, localeName: l10n.localeName),
                    if (entry.accountId case final id?)
                      accountNameFor(l10n, accounts, id),
                  ]),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MoneyText(entry.amount),
                    IconButton(
                      key: ValueKey('circle-entry-delete-${entry.id}'),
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

  Future<void> _openEntry(Debt debt, DebtEntryKind kind) =>
      _showForm(context, _CircleEntrySheet(debt: debt, kind: kind));

  Future<void> _deleteEntry(Debt debt, DebtEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DebtsCubit>();
    if (!await confirmDelete(
      context,
      title: circleEntryLabel(l10n, entry),
      body: l10n.debtEntryDeleteConfirmBody,
    )) {
      return;
    }
    final ok = await cubit.deleteEntry(debt.id, entry.id);
    if (ok) {
      AppFeedback.instance.play(FeedbackCue.removal);
    }
    if (mounted) {
      setState(() => _error = ok ? null : l10n.commonDeleteFailed);
    }
  }

  Future<void> _delete(Debt debt) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DebtsCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(
      context,
      title: debt.personName,
      body: l10n.circleDeleteConfirmBody,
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
      l10n.circleDeletedMessage,
      cue: FeedbackCue.removal,
      onUndo: () => cubit.restore(removed),
    );
  }
}

String circleEntryLabel(AppLocalizations l10n, DebtEntry entry) =>
    entry.kind == DebtEntryKind.principal
    ? l10n.circleEntryPayment
    : l10n.circleEntryPayout;

/// All turns at a glance: paid ones filled, the user's own marked.
class _Turns extends StatelessWidget {
  const _Turns({required this.debt, required this.circle});

  final Debt debt;
  final MoneyCircle circle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: l10n.digits(
        l10n.circleTurnsSemantics(
          debt.turnsPaid,
          circle.turnCount,
          circle.myTurn,
        ),
      ),
      excludeSemantics: true,
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (var turn = 1; turn <= circle.turnCount; turn++)
            () {
              final paid = turn <= debt.turnsPaid;
              final mine = turn == circle.myTurn;
              return Container(
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: paid ? scheme.primary : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: mine
                      ? Border.all(color: scheme.secondary, width: 3)
                      : null,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    l10n.digits('$turn'),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: paid ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                ),
              );
            }(),
        ],
      ),
    );
  }
}

/// Confirms paying a turn or collecting the pot: only the account and the
/// day can differ, the amount is agreed.
class _CircleEntrySheet extends StatefulWidget {
  const _CircleEntrySheet({required this.debt, required this.kind});

  final Debt debt;
  final DebtEntryKind kind;

  @override
  State<_CircleEntrySheet> createState() => _CircleEntrySheetState();
}

class _CircleEntrySheetState extends State<_CircleEntrySheet> {
  String? _accountId;
  DateTime _date = DateTime.now();
  var _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // The account of the last payment, which is usually the same.
    for (final entry in widget.debt.entries) {
      _accountId = entry.accountId ?? _accountId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final circle = widget.debt.circle!;
    final isPayment = widget.kind == DebtEntryKind.principal;
    return FormSheetScaffold(
      error: _error,
      title: isPayment
          ? l10n.digits(l10n.circlePayTurn(widget.debt.turnsPaid + 1))
          : l10n.circleCollect,
      action: FilledButton.icon(
        key: const ValueKey('circle-entry-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(l10n.commonSave),
      ),
      children: [
        MoneyText(
          isPayment ? circle.installment : circle.payout,
          style: Theme.of(context).textTheme.headlineMedium,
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
          onChanged: (date) => setState(() => _date = date),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DebtsCubit>();
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await cubit.addCircleEntry(
      debtId: widget.debt.id,
      kind: widget.kind,
      date: _date,
      accountId: _accountId,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      navigator.pop();
      showAppSnack(
        context,
        l10n.circleSavedMessage,
        cue: widget.kind == DebtEntryKind.principal
            ? FeedbackCue.success
            : FeedbackCue.celebration,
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

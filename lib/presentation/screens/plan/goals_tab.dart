import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/savings_goal.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/plan/goals_cubit.dart';
import '../../cubits/plan/plan_failure.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/feedback/inline_error.dart';
import '../../widgets/forms/plan_form_fields.dart';
import '../../widgets/forms/visual_option_pickers.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_formatters.dart';

const _goalIcons = <String, IconData>{
  'savings': Icons.savings_outlined,
  'phone': Icons.phone_iphone,
  'laptop': Icons.laptop_mac,
  'flight': Icons.flight_takeoff,
  'shield': Icons.health_and_safety_outlined,
  'ring': Icons.favorite_border,
  'school': Icons.school_outlined,
  'car': Icons.directions_car_outlined,
  'home': Icons.home_outlined,
  'star': Icons.star_outline,
};

IconData _goalIcon(String key) => _goalIcons[key] ?? Icons.savings_outlined;

/// Virtual savings goals with contributions and withdrawals.
class GoalsTab extends StatelessWidget {
  const GoalsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<GoalsCubit, GoalsState>(
      builder: (context, state) {
        switch (state.status) {
          case PlanStatus.loading:
            return const LoadingSkeleton();
          case PlanStatus.failure:
            return LoadErrorView(
              title: l10n.goalsLoadError,
              onRetry: context.read<GoalsCubit>().load,
            );
          case PlanStatus.ready:
            break;
        }
        if (state.goals.isEmpty) {
          return EmptyState(
            icon: Icons.flag_outlined,
            title: l10n.goalsEmptyTitle,
            body: l10n.goalsEmptyBody,
            action: FilledButton.icon(
              key: const ValueKey('goals-add-button'),
              onPressed: () => _showGoalEditor(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.addGoal),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: responsivePagePadding(constraints),
            children: [
              Text(
                l10n.goalsVirtualNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonalIcon(
                  key: const ValueKey('goals-add-button'),
                  onPressed: () => _showGoalEditor(context),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addGoal),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final goal in state.active) ...[
                _GoalCard(goal: goal),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (state.reached.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.goalsReachedSection,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final goal in state.reached) ...[
                  _GoalCard(goal: goal),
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

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final SavingsGoal goal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    final monthly = goal.monthlyNeeded(DateTime.now());
    final percent = (goal.progress * 100).round();
    final textTheme = Theme.of(context).textTheme;
    final color = Color(goal.colorValue);
    return Card(
      child: InkWell(
        onTap: () => _showGoalDetails(context, goal.id),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Semantics(
                label: l10n.digits('$percent%'),
                child: GoalRing(
                  progress: goal.progress,
                  icon: _goalIcon(goal.iconKey),
                  color: color,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.name, style: textTheme.titleMedium),
                    Text(
                      l10n.goalSavedOf(
                        formatMoneyIn(context, goal.saved),
                        formatMoneyIn(context, goal.target),
                      ),
                      style: textTheme.bodyMedium,
                    ),
                    if (monthly != null)
                      Text(
                        l10n.goalMonthlyNeeded(formatMoneyIn(context, monthly)),
                        style: textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              if (goal.isReached)
                Icon(
                  Icons.emoji_events,
                  color: colors.success,
                  semanticLabel: l10n.goalReached,
                )
              else
                // The ring already says it.
                ExcludeSemantics(
                  child: Text(
                    l10n.digits('$percent%'),
                    textDirection: TextDirection.ltr,
                    style: textTheme.titleMedium?.copyWith(
                      color: readableOn(context, color),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The goal's icon inside a ring that fills as money is put aside.
class GoalRing extends StatelessWidget {
  const GoalRing({
    required this.progress,
    required this.icon,
    required this.color,
    this.size = 56,
    super.key,
  });

  final double progress;
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final readable = readableOn(context, color);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              strokeWidth: size * 0.09,
              strokeCap: StrokeCap.round,
              color: readable,
              backgroundColor: readable.withValues(alpha: 0.16),
            ),
            Icon(icon, size: size * 0.42, color: readable),
          ],
        ),
      ),
    );
  }
}

Future<void> _showGoalEditor(BuildContext context, {SavingsGoal? goal}) {
  final cubit = context.read<GoalsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _GoalEditorSheet(goal: goal),
    ),
  );
}

Future<void> _showGoalDetails(BuildContext context, String goalId) {
  final cubit = context.read<GoalsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _GoalDetailsSheet(goalId: goalId),
    ),
  );
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({this.goal});

  final SavingsGoal? goal;

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.goal?.name);
  late final _targetController = TextEditingController(
    text: widget.goal?.target.toInputString(),
  );
  late DateTime? _deadline = widget.goal?.deadline;
  late String? _accountId = widget.goal?.linkedAccountId;
  late String _iconKey = widget.goal?.iconKey ?? 'savings';
  late int _colorValue = widget.goal?.colorValue ?? accountColorValues.first;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FormSheetScaffold(
      formKey: _formKey,
      error: _error,
      title: widget.goal == null ? l10n.addGoal : l10n.editGoal,
      action: FilledButton.icon(
        key: const ValueKey('goal-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(l10n.commonSave),
      ),
      children: [
        TextFormField(
          key: const ValueKey('goal-name-field'),
          controller: _nameController,
          maxLength: 60,
          decoration: InputDecoration(labelText: l10n.goalNameLabel),
          validator: (v) =>
              (v?.trim().isEmpty ?? true) ? l10n.goalNameRequired : null,
        ),
        AmountField(
          fieldKey: const ValueKey('goal-target-field'),
          controller: _targetController,
          label: l10n.goalTargetLabel,
        ),
        DateField(
          label: l10n.goalDeadlineLabel,
          value: _deadline,
          emptyLabel: l10n.goalNoDeadline,
          firstDate: DateTime.now(),
          onChanged: (d) => setState(() => _deadline = d),
          onCleared: () => setState(() => _deadline = null),
        ),
        OptionalAccountField(
          accounts: watchActiveAccounts(context),
          value: _accountId,
          onChanged: (id) => setState(() => _accountId = id),
          label: l10n.goalLinkedAccountLabel,
          noneLabel: l10n.debtNoAccount,
        ),
        Text(
          l10n.accountIconLabel,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        IconOptionPicker(
          options: _goalIcons,
          selected: _iconKey,
          onChanged: (key) => setState(() => _iconKey = key),
        ),
        Text(
          l10n.accountColorLabel,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        ColorOptionPicker(
          selected: _colorValue,
          onChanged: (color) => setState(() => _colorValue = color),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<GoalsCubit>();
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await cubit.save(
      id: widget.goal?.id,
      name: _nameController.text,
      target: Money.tryParse(_targetController.text)!,
      iconKey: _iconKey,
      colorValue: _colorValue,
      deadline: _deadline,
      linkedAccountId: _accountId,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      navigator.pop();
      showAppSnack(context, l10n.goalSavedMessage, cue: FeedbackCue.success);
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

class _GoalDetailsSheet extends StatefulWidget {
  const _GoalDetailsSheet({required this.goalId});

  final String goalId;

  @override
  State<_GoalDetailsSheet> createState() => _GoalDetailsSheetState();
}

class _GoalDetailsSheetState extends State<_GoalDetailsSheet> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final goal = context.select<GoalsCubit, SavingsGoal?>(
      (cubit) => cubit.state.byId(widget.goalId),
    );
    if (goal == null) {
      return const SizedBox(height: 120);
    }
    final entries = goal.entries.toList()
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
                Expanded(child: SheetTitle(goal.name)),
                IconButton(
                  tooltip: l10n.commonEdit,
                  onPressed: () => _showGoalEditor(context, goal: goal),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: l10n.commonDelete,
                  onPressed: () => _delete(context, goal),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            InlineError(_error),
            Text(
              l10n.goalSavedOf(
                formatMoneyIn(context, goal.saved),
                formatMoneyIn(context, goal.target),
              ),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                FilledButton.icon(
                  key: const ValueKey('goal-contribute-button'),
                  onPressed: () => _showEntry(context, goal, withdraw: false),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.goalContribute),
                ),
                if (goal.saved.isPositive)
                  OutlinedButton.icon(
                    onPressed: () => _showEntry(context, goal, withdraw: true),
                    icon: const Icon(Icons.remove),
                    label: Text(l10n.goalWithdraw),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final entry in entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  entry.amount.isNegative ? Icons.remove : Icons.add,
                ),
                title: Text(
                  entry.amount.isNegative
                      ? l10n.goalWithdraw
                      : l10n.goalContribute,
                ),
                subtitle: Text(
                  l10n.details([
                    formatShortDate(
                      entry.date,
                      localeName: l10n.localeName,
                    ),
                    ?entry.note,
                  ]),
                ),
                trailing: MoneyText(entry.amount.abs()),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, SavingsGoal goal) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<GoalsCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(
      context,
      title: goal.name,
      body: l10n.goalDeleteConfirmBody,
    )) {
      return;
    }
    final removed = await cubit.delete(goal.id);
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
      l10n.goalDeletedMessage,
      cue: FeedbackCue.removal,
      onUndo: () => cubit.restore(removed),
    );
  }

  Future<void> _showEntry(
    BuildContext context,
    SavingsGoal goal, {
    required bool withdraw,
  }) {
    final cubit = context.read<GoalsCubit>();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _GoalEntrySheet(goal: goal, withdraw: withdraw),
      ),
    );
  }
}

class _GoalEntrySheet extends StatefulWidget {
  const _GoalEntrySheet({required this.goal, required this.withdraw});

  final SavingsGoal goal;
  final bool withdraw;

  @override
  State<_GoalEntrySheet> createState() => _GoalEntrySheetState();
}

class _GoalEntrySheetState extends State<_GoalEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FormSheetScaffold(
      formKey: _formKey,
      error: _error,
      title: widget.withdraw ? l10n.goalWithdraw : l10n.goalContribute,
      action: FilledButton.icon(
        key: const ValueKey('goal-entry-save-button'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(l10n.commonSave),
      ),
      children: [
        Text(
          l10n.goalsVirtualNote,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        AmountField(
          fieldKey: const ValueKey('goal-entry-amount-field'),
          controller: _amountController,
          label: l10n.debtAmountLabel,
          autofocus: true,
          validator: (amount) => widget.withdraw && amount > widget.goal.saved
              ? l10n.goalWithdrawTooHigh(
                  formatMoneyIn(context, widget.goal.saved),
                )
              : null,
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
    final cubit = context.read<GoalsCubit>();
    final navigator = Navigator.of(context);
    final amount = Money.tryParse(_amountController.text)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await cubit.addEntry(
      goalId: widget.goal.id,
      amount: widget.withdraw ? -amount : amount,
      date: _date,
      note: _noteController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (ok) {
      final goal = widget.goal;
      final reached =
          !widget.withdraw &&
          !goal.isReached &&
          goal.saved + amount >= goal.target;
      navigator.pop();
      showAppSnack(
        context,
        reached
            ? l10n.goalReachedCelebration(goal.name)
            : l10n.goalSavedMessage,
        cue: reached ? FeedbackCue.celebration : FeedbackCue.success,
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

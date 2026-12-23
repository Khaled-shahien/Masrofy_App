import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/account_movement.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../widgets/accounts/account_failure_text.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/show_add_transaction_sheet.dart';
import '../../widgets/transactions/transaction_formatters.dart';

/// Transfers and balance adjustments, newest first. They live apart from
/// income/expense transactions because they never count as either.
class MovementsList extends StatelessWidget {
  const MovementsList({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<AccountsCubit>().state;
    final movements = state.movements;
    if (movements.isEmpty) {
      return EmptyState(
        icon: Icons.swap_horiz,
        title: l10n.activityTransfersEmpty,
        body: l10n.activityTransfersBody,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final movement in movements)
          Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: ListTile(
              key: ValueKey('movement-${movement.id}'),
              leading: Icon(
                movement.kind == MovementKind.transfer
                    ? Icons.swap_horiz
                    : Icons.tune,
              ),
              title: Text(
                _title(
                  l10n,
                  state,
                  movement,
                  rtl: Directionality.of(context) == TextDirection.rtl,
                ),
              ),
              subtitle: Text(
                [
                  formatShortDate(movement.date, localeName: l10n.localeName),
                  ?movement.note,
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MoneyText(
                    movement.kind == MovementKind.adjustment &&
                            movement.fromAccountId != null
                        ? -movement.amount
                        : movement.amount,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    tooltip: l10n.commonDelete,
                    onPressed: () => _delete(context, movement),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              onTap: movement.kind == MovementKind.transfer
                  ? () => showAddTransactionSheet(context, movement: movement)
                  : null,
            ),
          ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  String _title(
    AppLocalizations l10n,
    AccountsState state,
    AccountMovement movement, {
    required bool rtl,
  }) {
    String name(String? id) =>
        id == null ? '' : accountNameFor(l10n, state, id);
    return switch (movement.kind) {
      MovementKind.transfer =>
        '${name(movement.fromAccountId)} ${rtl ? '←' : '→'} '
            '${name(movement.toAccountId)}',
      MovementKind.adjustment =>
        '${l10n.movementAdjustment} · '
            '${name(movement.toAccountId ?? movement.fromAccountId)}',
    };
  }

  Future<void> _delete(BuildContext context, AccountMovement movement) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<AccountsCubit>();
    final removed = await cubit.deleteMovement(movement.id);
    if (removed == null) {
      showAppSnackOn(
        messenger,
        l10n,
        localizedAccountFailure(
          l10n,
          cubit.state.failure ?? AccountsFailure.save,
        ),
        cue: FeedbackCue.error,
      );
      return;
    }
    showAppSnackOn(
      messenger,
      l10n,
      l10n.movementDeletedMessage,
      onUndo: () => cubit.restoreMovement(removed),
      cue: FeedbackCue.removal,
    );
  }
}

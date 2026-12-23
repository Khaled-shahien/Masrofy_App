import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/usecases/accounts/account_balances.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../widgets/accounts/account_failure_text.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/feedback/inline_error.dart';

/// Asks for the real balance and records the difference as an adjustment.
Future<void> showReconcileDialog(BuildContext context, AccountBalance balance) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ReconcileDialog(balance: balance),
  );
}

class _ReconcileDialog extends StatefulWidget {
  const _ReconcileDialog({required this.balance});

  final AccountBalance balance;

  @override
  State<_ReconcileDialog> createState() => _ReconcileDialogState();
}

class _ReconcileDialogState extends State<_ReconcileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _amountController = TextEditingController(
    text: widget.balance.balance.toInputString(),
  );
  final _reasonController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        l10n.reconcileTitle(
          localizedAccountName(
            AppLocalizations.of(context),
            widget.balance.account,
          ),
        ),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.reconcileExplanation),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const ValueKey('reconcile-amount-field'),
                controller: _amountController,
                autofocus: true,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.reconcileActualLabel,
                  suffixText: l10n.currencySymbol,
                ),
                validator: (value) =>
                    Money.tryParse(value, allowNegative: true) == null
                    ? l10n.transactionAmountRequired
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _reasonController,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: l10n.reconcileReasonLabel,
                ),
              ),
              InlineError(_error),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey('reconcile-save-button'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final cubit = context.read<AccountsCubit>();
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await cubit.reconcile(
      accountId: widget.balance.account.id,
      actualBalance: Money.tryParse(
        _amountController.text,
        allowNegative: true,
      )!,
      reason: _reasonController.text,
    );
    if (!mounted) {
      return;
    }
    if (result == null) {
      setState(() {
        _saving = false;
        _error = localizedAccountFailure(
          l10n,
          cubit.state.failure ?? AccountsFailure.save,
        );
      });
      return;
    }
    navigator.pop();
    showAppSnackOn(
      messenger,
      l10n,
      result ? l10n.reconcileSavedMessage : l10n.reconcileNoChange,
      cue: result ? FeedbackCue.success : null,
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../accounts/account_visuals.dart';
import '../feedback/inline_error.dart';
import '../transactions/transaction_formatters.dart';

/// Money input with exact parsing (Arabic digits accepted).
class AmountField extends StatelessWidget {
  const AmountField({
    required this.controller,
    required this.label,
    this.fieldKey,
    this.validator,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final Key? fieldKey;
  final bool autofocus;

  /// Extra validation after the amount parsed successfully.
  final String? Function(Money amount)? validator;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      key: fieldKey,
      controller: controller,
      autofocus: autofocus,
      textDirection: TextDirection.ltr,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: l10n.currencySymbol,
        prefixIcon: const Icon(Icons.payments_outlined),
      ),
      validator: (value) {
        final amount = Money.tryParse(value);
        if (amount == null || amount < Money.minInput) {
          return l10n.transactionAmountRequired;
        }
        return validator?.call(amount);
      },
    );
  }
}

/// Optional account picker; `null` means "no account".
class OptionalAccountField extends StatelessWidget {
  const OptionalAccountField({
    required this.accounts,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.noneLabel,
    this.fieldKey,
    super.key,
  });

  final List<Account> accounts;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;
  final String noneLabel;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final known = value != null && accounts.any((a) => a.id == value);
    return DropdownButtonFormField<String>(
      key: fieldKey,
      initialValue: known ? value : '',
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
      ),
      items: [
        DropdownMenuItem(value: '', child: Text(noneLabel)),
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Row(
              children: [
                Icon(
                  accountIcon(account.iconKey),
                  size: AppIconSizes.sm,
                  color: Color(account.colorValue),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    localizedAccountName(AppLocalizations.of(context), account),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
      onChanged: (id) => onChanged(id == null || id.isEmpty ? null : id),
    );
  }
}

/// A tappable date row; [onCleared] adds a clear button for optional dates.
class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.emptyLabel,
    this.onCleared,
    this.firstDate,
    super.key,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? emptyLabel;
  final VoidCallback? onCleared;
  final DateTime? firstDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = value;
    Future<void> pick() async {
      final now = DateTime.now();
      final first = firstDate ?? DateTime(2000);
      final initial = date ?? now;
      final picked = await showDatePicker(
        context: context,
        // A deadline that has passed is before [firstDate]; the picker
        // refuses to open on a day outside its range.
        initialDate: initial.isBefore(first) ? first : initial,
        firstDate: first,
        lastDate: DateTime(now.year + 30),
      );
      if (picked != null) {
        onChanged(picked);
      }
    }

    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: pick,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.calendar_month_outlined),
            suffixIcon: date != null && onCleared != null
                ? IconButton(
                    tooltip: l10n.commonClearDates,
                    onPressed: onCleared,
                    icon: const Icon(Icons.close),
                  )
                : null,
          ),
          child: Text(
            date == null
                ? emptyLabel ?? ''
                : formatDay(date, localeName: l10n.localeName),
          ),
        ),
      ),
    );
  }
}

/// Consistent header for sheets.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
      ),
    );
  }
}

/// Scrollable sheet body with the keyboard inset and a bottom action.
class FormSheetScaffold extends StatelessWidget {
  const FormSheetScaffold({
    required this.title,
    required this.children,
    required this.action,
    this.formKey,
    this.error,
    super.key,
  });

  /// Why the last save failed; shown above [action].
  final String? error;

  /// Left out by sheets that have nothing to validate.
  final GlobalKey<FormState>? formKey;
  final String title;
  final List<Widget> children;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.md,
        end: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Form(
        key: formKey,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetTitle(title),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in children) ...[
                        child,
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  ),
                ),
              ),
              InlineError(error),
              const SizedBox(height: AppSpacing.xs),
              action,
            ],
          ),
        ),
      ),
    );
  }
}

/// Status pill that never relies on color alone (icon + text).
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    required this.icon,
    required this.color,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadii.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: AppSpacing.xxs),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks before deleting; returns true when confirmed.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      scrollable: true,
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.commonDelete),
        ),
      ],
    ),
  );
  return result ?? false;
}

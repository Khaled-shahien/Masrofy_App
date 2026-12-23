import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/import/csv_import_plan.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/import/csv_import_cubit.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/money_text.dart';

/// Rows shown in the preview list; the summary counts every row.
const _previewLimit = 100;

/// Import transactions from a CSV file: map columns, review, then write.
class CsvImportScreen extends StatefulWidget {
  const CsvImportScreen({super.key});

  @override
  State<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends State<CsvImportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final accounts = context.read<AccountsCubit>().state.activeAccounts;
      unawaited(
        context.read<CsvImportCubit>().pick(
          accountId: accounts.isEmpty ? null : accounts.first.id,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Accounts may still be loading when the file opens: pick the first
    // active account as soon as one is known.
    void selectDefaultAccount() {
      final cubit = context.read<CsvImportCubit>();
      final accounts = context.read<AccountsCubit>().state.activeAccounts;
      if (cubit.state.status == CsvImportStatus.reviewing &&
          cubit.state.accountId == null &&
          accounts.isNotEmpty) {
        cubit.selectAccount(accounts.first.id);
      }
    }

    return BlocListener<AccountsCubit, AccountsState>(
      listener: (context, _) => selectDefaultAccount(),
      child: BlocConsumer<CsvImportCubit, CsvImportState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          if (state.status == CsvImportStatus.reviewing) {
            selectDefaultAccount();
          } else if (state.status == CsvImportStatus.cancelled) {
            if (context.canPop()) {
              context.pop();
            }
          } else if (state.status == CsvImportStatus.done) {
            showAppSnack(
              context,
              l10n.digits(l10n.csvImportDone(state.importedCount)),
              cue: FeedbackCue.success,
            );
            if (context.canPop()) {
              context.pop();
            }
          }
        },
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.csvImportTitle)),
            body: SafeArea(child: _body(context, l10n, state)),
            bottomNavigationBar:
                state.status == CsvImportStatus.reviewing ||
                    state.status == CsvImportStatus.importing
                ? SafeArea(
                    minimum: const EdgeInsets.all(AppSpacing.md),
                    child: FilledButton.icon(
                      key: const ValueKey('csv-import-button'),
                      onPressed: state.canImport
                          ? () => _confirmImport(context, l10n, state)
                          : null,
                      icon: state.status == CsvImportStatus.importing
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_done_outlined),
                      label: Text(
                        l10n.digits(l10n.csvImportAction(state.readyCount)),
                      ),
                    ),
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    CsvImportState state,
  ) {
    switch (state.status) {
      case CsvImportStatus.picking || CsvImportStatus.cancelled:
        return const Center(child: CircularProgressIndicator());
      case CsvImportStatus.failed:
        return _FailureView(error: state.error);
      case CsvImportStatus.reviewing ||
          CsvImportStatus.importing ||
          CsvImportStatus.done:
        return _ReviewView(state: state);
    }
  }

  Future<void> _confirmImport(
    BuildContext context,
    AppLocalizations l10n,
    CsvImportState state,
  ) async {
    final cubit = context.read<CsvImportCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.digits(l10n.csvImportConfirmTitle(state.readyCount))),
        content: Text(l10n.csvImportConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey('csv-import-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await cubit.importRows();
    }
  }
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.error});

  final CsvImportError? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final message = switch (error) {
      CsvImportError.tooLarge => l10n.csvImportTooLarge,
      CsvImportError.tooManyRows => l10n.csvImportTooManyRows,
      CsvImportError.invalidFile => l10n.csvImportInvalidFile,
      _ => l10n.csvImportUnreadable,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: AppSpacing.md),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              key: const ValueKey('csv-import-pick-again'),
              onPressed: () {
                final accounts = context
                    .read<AccountsCubit>()
                    .state
                    .activeAccounts;
                unawaited(
                  context.read<CsvImportCubit>().pick(
                    accountId: accounts.isEmpty ? null : accounts.first.id,
                  ),
                );
              },
              child: Text(l10n.csvImportPickAnother),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewView extends StatelessWidget {
  const _ReviewView({required this.state});

  final CsvImportState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final source = state.source!;
    final mapping = state.mapping!;
    final cubit = context.read<CsvImportCubit>();
    final header = source.table.rows.first;
    final columnCount = source.table.columnCount;
    final accounts = context.watch<AccountsCubit>().state.activeAccounts;
    final enabled = state.status == CsvImportStatus.reviewing;

    String columnLabel(int index) {
      final name = index < header.length ? header[index].trim() : '';
      return mapping.hasHeader && name.isNotEmpty
          ? name
          : l10n.digits(l10n.csvImportColumnNumber(index + 1));
    }

    List<DropdownMenuItem<int?>> columnItems({required bool optional}) => [
      if (optional)
        DropdownMenuItem<int?>(child: Text(l10n.csvImportColumnNone)),
      for (var i = 0; i < columnCount; i++)
        DropdownMenuItem<int?>(
          value: i,
          child: Text(
            columnLabel(i),
            overflow: TextOverflow.fade,
            softWrap: false,
          ),
        ),
    ];

    final ready = state.preview.count(CsvRowStatus.ready);
    final duplicates = state.preview.count(CsvRowStatus.duplicate);
    final invalid = state.preview.count(CsvRowStatus.invalid);
    final rows = state.preview.rows.take(_previewLimit).toList();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          source.fileName,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          l10n.csvImportIntro,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        _Dropdown<String>(
          fieldKey: 'csv-account',
          label: l10n.csvImportAccountLabel,
          value: state.accountId,
          enabled: enabled,
          items: [
            for (final account in accounts)
              DropdownMenuItem(
                value: account.id,
                child: Text(
                  localizedAccountName(AppLocalizations.of(context), account),
                ),
              ),
          ],
          onChanged: (id) {
            if (id != null) {
              cubit.selectAccount(id);
            }
          },
        ),
        SwitchListTile(
          key: const ValueKey('csv-has-header'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.csvImportHasHeader),
          value: mapping.hasHeader,
          onChanged: enabled
              ? (value) =>
                    cubit.updateMapping(mapping.copyWith(hasHeader: value))
              : null,
        ),
        _Dropdown<int?>(
          fieldKey: 'csv-date-column',
          label: l10n.csvImportDateColumn,
          value: mapping.dateColumn,
          enabled: enabled,
          items: columnItems(optional: false),
          onChanged: (column) {
            if (column != null) {
              cubit.updateMapping(mapping.copyWith(dateColumn: column));
            }
          },
        ),
        _Dropdown<CsvDateFormat>(
          fieldKey: 'csv-date-format',
          label: l10n.csvImportDateFormat,
          value: mapping.dateFormat,
          enabled: enabled,
          items: [
            for (final format in CsvDateFormat.values)
              DropdownMenuItem(
                value: format,
                child: Text(_dateFormatLabel(format)),
              ),
          ],
          onChanged: (format) {
            if (format != null) {
              cubit.updateMapping(mapping.copyWith(dateFormat: format));
            }
          },
        ),
        _Dropdown<CsvAmountMode>(
          fieldKey: 'csv-amount-mode',
          label: l10n.csvImportAmountMode,
          value: mapping.amountMode,
          enabled: enabled,
          items: [
            for (final mode in CsvAmountMode.values)
              DropdownMenuItem(
                value: mode,
                child: Text(
                  _amountModeLabel(l10n, mode),
                  overflow: TextOverflow.fade,
                  softWrap: false,
                ),
              ),
          ],
          onChanged: (mode) {
            if (mode == null) {
              return;
            }
            final needsCredit = mode == CsvAmountMode.debitCredit;
            cubit.updateMapping(
              mapping.copyWith(
                amountMode: mode,
                creditColumn: () => needsCredit
                    ? mapping.creditColumn ??
                          (mapping.amountColumn + 1 < columnCount
                              ? mapping.amountColumn + 1
                              : null)
                    : null,
              ),
            );
          },
        ),
        _Dropdown<int?>(
          fieldKey: 'csv-amount-column',
          label: mapping.amountMode == CsvAmountMode.debitCredit
              ? l10n.csvImportMoneyOutColumn
              : l10n.csvImportAmountColumn,
          value: mapping.amountColumn,
          enabled: enabled,
          items: columnItems(optional: false),
          onChanged: (column) {
            if (column != null) {
              cubit.updateMapping(mapping.copyWith(amountColumn: column));
            }
          },
        ),
        if (mapping.amountMode == CsvAmountMode.debitCredit)
          _Dropdown<int?>(
            fieldKey: 'csv-credit-column',
            label: l10n.csvImportMoneyInColumn,
            value: mapping.creditColumn,
            enabled: enabled,
            items: columnItems(optional: true),
            onChanged: (column) => cubit.updateMapping(
              mapping.copyWith(creditColumn: () => column),
            ),
          ),
        _Dropdown<int?>(
          fieldKey: 'csv-note-column',
          label: l10n.csvImportNoteColumn,
          value: mapping.noteColumn,
          enabled: enabled,
          items: columnItems(optional: true),
          onChanged: (column) =>
              cubit.updateMapping(mapping.copyWith(noteColumn: () => column)),
        ),
        _Dropdown<int?>(
          fieldKey: 'csv-category-column',
          label: l10n.csvImportCategoryColumn,
          value: mapping.categoryColumn,
          enabled: enabled,
          items: columnItems(optional: true),
          onChanged: (column) => cubit.updateMapping(
            mapping.copyWith(categoryColumn: () => column),
          ),
        ),
        Text(
          l10n.csvImportCategoryHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            Chip(
              key: const ValueKey('csv-count-ready'),
              avatar: const Icon(Icons.check_circle_outline, size: 18),
              label: Text(l10n.digits(l10n.csvImportReadyCount(ready))),
            ),
            Chip(
              key: const ValueKey('csv-count-duplicate'),
              avatar: const Icon(Icons.copy_all_outlined, size: 18),
              label: Text(
                l10n.digits(l10n.csvImportDuplicateCount(duplicates)),
              ),
            ),
            Chip(
              key: const ValueKey('csv-count-invalid'),
              avatar: const Icon(Icons.error_outline, size: 18),
              label: Text(l10n.digits(l10n.csvImportInvalidCount(invalid))),
            ),
          ],
        ),
        if (duplicates > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.csvImportDuplicateNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        if (state.error == CsvImportError.saveFailed) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.csvImportSaveFailed,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        for (final row in rows) _PreviewRow(row: row),
        if (state.preview.rows.length > _previewLimit)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              l10n.digits(
                l10n.csvImportMoreRows(
                  state.preview.rows.length - _previewLimit,
                ),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

String _dateFormatLabel(CsvDateFormat format) => switch (format) {
  CsvDateFormat.dayMonthYear => 'DD/MM/YYYY',
  CsvDateFormat.yearMonthDay => 'YYYY-MM-DD',
  CsvDateFormat.monthDayYear => 'MM/DD/YYYY',
};

String _amountModeLabel(AppLocalizations l10n, CsvAmountMode mode) =>
    switch (mode) {
      CsvAmountMode.signed => l10n.csvImportModeSigned,
      CsvAmountMode.debitCredit => l10n.csvImportModeDebitCredit,
      CsvAmountMode.allExpenses => l10n.csvImportModeAllExpenses,
      CsvAmountMode.allIncome => l10n.csvImportModeAllIncome,
    };

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.row});

  final CsvImportRow row;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final transaction = row.transaction;
    final (icon, color, status) = switch (row.status) {
      CsvRowStatus.ready => (
        Icons.check_circle_outline,
        theme.colorScheme.primary,
        l10n.csvImportStatusReady,
      ),
      CsvRowStatus.duplicate => (
        Icons.copy_all_outlined,
        theme.colorScheme.outline,
        l10n.csvImportStatusDuplicate,
      ),
      CsvRowStatus.invalid => (
        Icons.error_outline,
        theme.colorScheme.error,
        _issueLabel(l10n, row.issue),
      ),
    };
    final line = l10n.digits(l10n.csvImportLine(row.lineNumber));
    final subtitle = transaction == null
        ? '$line · $status'
        : [
            line,
            intl.DateFormat.yMMMd(l10n.localeName).format(transaction.date),
            if (transaction.note != null) transaction.note!,
            status,
          ].join(' · ');
    return ListTile(
      key: ValueKey('csv-row-${row.lineNumber}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: transaction == null
          ? Text(status)
          : MoneyText(
              transaction.type == TransactionType.expense
                  ? -transaction.amount
                  : transaction.amount,
              textAlign: TextAlign.start,
            ),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}

String _issueLabel(AppLocalizations l10n, CsvRowIssue? issue) =>
    switch (issue) {
      CsvRowIssue.badDate => l10n.csvImportIssueDate,
      CsvRowIssue.badAmount => l10n.csvImportIssueAmount,
      CsvRowIssue.zeroAmount => l10n.csvImportIssueZero,
      CsvRowIssue.conflictingAmounts => l10n.csvImportIssueBoth,
      CsvRowIssue.noCategory || null => l10n.csvImportIssueCategory,
    };

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.enabled,
  });

  final String fieldKey;
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: DropdownButtonFormField<T>(
        // The value is owned by the cubit; a new key resets the field.
        key: ValueKey('$fieldKey-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: items,
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
}

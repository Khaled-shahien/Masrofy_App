import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../data/catalog/account_presets.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/usecases/accounts/account_usecases.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../widgets/accounts/account_failure_text.dart';
import '../../widgets/accounts/account_visuals.dart';

Future<void> showAccountEditorSheet(BuildContext context, {Account? account}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AccountEditorSheet(account: account),
  );
}

/// Creates or edits an account. Never asks for card numbers, PINs or
/// passwords (PHASE_01_SECURITY_AUDIT S-1).
class AccountEditorSheet extends StatefulWidget {
  const AccountEditorSheet({this.account, super.key});

  final Account? account;

  @override
  State<AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends State<AccountEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _openingController = TextEditingController();
  final _limitController = TextEditingController();
  final _noteController = TextEditingController();
  AccountKind _kind = AccountKind.cash;
  String? _presetId;
  String _iconKey = 'payments';
  int _colorValue = accountColorValues.first;
  bool _includeInTotal = true;
  bool _saving = false;

  bool get _isEditing => widget.account != null;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    if (account == null) {
      return;
    }
    _nameController.text = account.name;
    _openingController.text = account.openingBalance.isZero
        ? ''
        : account.openingBalance.toInputString();
    _limitController.text = account.creditLimit?.toInputString() ?? '';
    _noteController.text = account.note ?? '';
    _kind = account.kind;
    _presetId = account.presetId;
    _iconKey = account.iconKey;
    _colorValue = account.colorValue;
    _includeInTotal = account.includeInTotal;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingController.dispose();
    _limitController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _applyPreset(AccountPreset preset) {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _presetId = preset.id;
      _kind = preset.kind;
      _iconKey = preset.iconKey;
      _colorValue = preset.colorValue;
      _nameController.text = preset.nameFor(l10n.localeName);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.md,
        end: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Form(
        key: _formKey,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? l10n.editAccount : l10n.addAccount,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isEditing) ...[
                        Text(
                          l10n.accountPresetsTitle,
                          style: textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final preset in accountPresets)
                              ChoiceChip(
                                key: ValueKey('account-preset-${preset.id}'),
                                avatar: Icon(
                                  accountIcon(preset.iconKey),
                                  size: AppIconSizes.sm,
                                  color: Color(preset.colorValue),
                                ),
                                label: Text(preset.nameFor(l10n.localeName)),
                                selected: _presetId == preset.id,
                                onSelected: (_) => _applyPreset(preset),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      TextFormField(
                        key: const ValueKey('account-name-field'),
                        controller: _nameController,
                        maxLength: maxAccountNameLength,
                        decoration: InputDecoration(
                          labelText: l10n.accountNameLabel,
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          return text.isEmpty ? l10n.accountNameRequired : null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<AccountKind>(
                        key: const ValueKey('account-kind-field'),
                        initialValue: _kind,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.accountKindFieldLabel,
                        ),
                        items: [
                          for (final kind in AccountKind.values)
                            DropdownMenuItem(
                              value: kind,
                              child: Text(accountKindLabel(l10n, kind)),
                            ),
                        ],
                        onChanged: (kind) =>
                            setState(() => _kind = kind ?? _kind),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        key: const ValueKey('account-opening-field'),
                        controller: _openingController,
                        textDirection: TextDirection.ltr,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.accountOpeningBalanceLabel,
                          helperText: _kind.isLiability
                              ? l10n.accountCardOpeningHelp
                              : l10n.accountOpeningBalanceHelp,
                          helperMaxLines: 2,
                          suffixText: l10n.currencySymbol,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          return Money.tryParse(value, allowNegative: true) ==
                                  null
                              ? l10n.transactionAmountRequired
                              : null;
                        },
                      ),
                      if (_kind == AccountKind.creditCard) ...[
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          key: const ValueKey('account-limit-field'),
                          controller: _limitController,
                          textDirection: TextDirection.ltr,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.accountCreditLimitLabel,
                            suffixText: l10n.currencySymbol,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return null;
                            }
                            return Money.tryParse(value) == null
                                ? l10n.transactionAmountRequired
                                : null;
                          },
                        ),
                      ],
                      if (!_kind.isLiability)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _includeInTotal,
                          onChanged: (value) =>
                              setState(() => _includeInTotal = value),
                          title: Text(l10n.accountIncludeInTotal),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(l10n.accountIconLabel, style: textTheme.labelLarge),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final MapEntry(key: key, value: icon)
                              in accountIconOptions.entries)
                            ChoiceChip(
                              label: Icon(icon, semanticLabel: key),
                              selected: _iconKey == key,
                              onSelected: (_) => setState(() => _iconKey = key),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(l10n.accountColorLabel, style: textTheme.labelLarge),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final color in accountColorValues)
                            _ColorSwatch(
                              color: Color(color),
                              selected: _colorValue == color,
                              onTap: () => setState(() => _colorValue = color),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _noteController,
                        maxLength: 120,
                        decoration: InputDecoration(
                          labelText: l10n.accountNoteLabel,
                          helperText: l10n.accountSecurityHint,
                          helperMaxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton.icon(
                key: const ValueKey('account-save-button'),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(l10n.commonSave),
              ),
            ],
          ),
        ),
      ),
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
    final opening = _openingController.text.trim().isEmpty
        ? Money.zero
        : Money.tryParse(_openingController.text, allowNegative: true)!;
    final limit = _limitController.text.trim().isEmpty
        ? null
        : Money.tryParse(_limitController.text);
    setState(() => _saving = true);
    final saved = await cubit.saveAccount(
      id: widget.account?.id,
      name: _nameController.text,
      kind: _kind,
      openingBalance: opening,
      creditLimit: limit,
      colorValue: _colorValue,
      iconKey: _iconKey,
      presetId: _presetId,
      includeInTotal: _kind.isLiability || _includeInTotal,
      note: _noteController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (saved == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            localizedAccountFailure(
              l10n,
              cubit.state.failure ?? AccountsFailure.save,
            ),
          ),
        ),
      );
      return;
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.accountSavedMessage)));
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: selected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 3,
                      )
                    : null,
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

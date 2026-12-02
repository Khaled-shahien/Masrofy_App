import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/usecases/transactions/save_split_transaction.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../categories/category_localization.dart';
import '../money_text.dart';

/// One editable row of a split.
class SplitPartDraft {
  SplitPartDraft({this.categoryId, String amount = ''})
    : amount = TextEditingController(text: amount);

  String? categoryId;
  final TextEditingController amount;

  Money? get parsedAmount => Money.tryParse(amount.text);

  void dispose() => amount.dispose();
}

/// Category + amount rows that must add up to [total].
class SplitPartsEditor extends StatefulWidget {
  const SplitPartsEditor({
    required this.parts,
    required this.categories,
    required this.total,
    required this.onChanged,
    super.key,
  });

  final List<SplitPartDraft> parts;
  final List<Category> categories;

  /// The purchase total from the amount field, or `null` while invalid.
  final Money? total;
  final VoidCallback onChanged;

  @override
  State<SplitPartsEditor> createState() => _SplitPartsEditorState();
}

class _SplitPartsEditorState extends State<SplitPartsEditor> {
  void _changed() {
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final assigned = Money.sum([
      for (final part in widget.parts) part.parsedAmount ?? Money.zero,
    ]);
    final total = widget.total;
    final left = total == null ? null : total - assigned;

    return Column(
      key: const ValueKey('split-parts-editor'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, part) in widget.parts.indexed) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('split-category-$index'),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  isExpanded: true,
                  initialValue:
                      widget.categories.any((c) => c.id == part.categoryId)
                      ? part.categoryId
                      : null,
                  decoration: InputDecoration(
                    labelText: l10n.transactionCategoryLabel,
                  ),
                  items: [
                    for (final category in widget.categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(
                          localizedCategoryName(l10n, category),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    part.categoryId = value;
                    _changed();
                  },
                  validator: (value) =>
                      value == null ? l10n.transactionCategoryRequired : null,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                flex: 2,
                child: TextFormField(
                  key: ValueKey('split-amount-$index'),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: part.amount,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.transactionAmountLabel,
                  ),
                  onChanged: (_) => _changed(),
                  validator: (value) {
                    final amount = Money.tryParse(value);
                    return amount == null || amount < Money.minInput
                        ? l10n.transactionAmountRequired
                        : null;
                  },
                ),
              ),
              IconButton(
                key: ValueKey('split-remove-$index'),
                tooltip: l10n.splitRemovePart,
                onPressed: widget.parts.length > 2
                    ? () {
                        widget.parts.removeAt(index).dispose();
                        _changed();
                      }
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('split-add-part'),
            onPressed: widget.parts.length < maxSplitParts
                ? () {
                    widget.parts.add(
                      SplitPartDraft(
                        // Pre-fill what is left, the usual last step.
                        amount: left != null && left.isPositive
                            ? left.toInputString()
                            : '',
                      ),
                    );
                    _changed();
                  }
                : null,
            icon: const Icon(Icons.add),
            label: Text(l10n.splitAddPart),
          ),
        ),
        if (left != null)
          Semantics(
            liveRegion: true,
            child: Row(
              key: const ValueKey('split-left'),
              children: [
                Icon(
                  left.isZero ? Icons.check_circle_outline : Icons.info_outline,
                  size: 18,
                  color: left.isZero
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: left.isZero
                      ? Text(l10n.splitBalanced)
                      : Text.rich(
                          TextSpan(
                            text: left.isNegative
                                ? '${l10n.splitOverBy} '
                                : '${l10n.splitLeftToAssign} ',
                            children: [
                              TextSpan(
                                text: formatMoneyIn(context, left.abs()),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

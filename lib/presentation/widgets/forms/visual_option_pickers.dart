import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../accounts/account_visuals.dart';

/// Names for [accountColorValues], read out by screen readers.
const _colorNames = <int, String>{
  0xFF2A9D8F: 'teal',
  0xFFC62828: 'red',
  0xFF5E35B1: 'purple',
  0xFF2E7D32: 'green',
  0xFFE65100: 'orange',
  0xFF6A1B9A: 'violet',
  0xFF1565C0: 'blue',
  0xFF00838F: 'cyan',
  0xFF37474F: 'grey',
  0xFF6D4C41: 'brown',
};

/// Single choice from a set of icons stored by key.
class IconOptionPicker extends StatelessWidget {
  const IconOptionPicker({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Map<String, IconData> options;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final MapEntry(:key, :value) in options.entries)
          ChoiceChip(
            key: ValueKey('icon-option-$key'),
            showCheckmark: false,
            label: Icon(value, semanticLabel: l10n.iconOptionName(key)),
            selected: selected == key,
            onSelected: (_) => onChanged(key),
          ),
      ],
    );
  }
}

/// Single choice from [accountColorValues].
class ColorOptionPicker extends StatelessWidget {
  const ColorOptionPicker({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final value in accountColorValues)
          _ColorSwatch(
            key: ValueKey('color-option-$value'),
            label: l10n.colorOptionName(_colorNames[value] ?? ''),
            color: Color(value),
            selected: selected == value,
            onTap: () => onChanged(value),
          ),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppDurations.fast,
                width: selected ? 36 : 32,
                height: selected ? 36 : 32,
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
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/category.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../forms/form_sheet.dart';
import '../layout/icon_badge.dart';
import 'category_localization.dart';
import 'category_visual_registry.dart';

/// Category choice as two rows of icons: the most useful ones first, the
/// rest one tap away in a sheet.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    this.errorText,
    super.key,
  });

  /// Every choice, in the order they should be offered.
  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.transactionCategoryLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        _CategoryGrid(
          categories: categories,
          selectedId: selectedId,
          onSelected: onSelected,
          rows: 2,
        ),
        if (errorText case final errorText?)
          Text(
            errorText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}

/// Opens every category in a sheet and returns the chosen one's ID.
Future<String?> showCategoryPicker(
  BuildContext context, {
  required List<Category> categories,
  String? selectedId,
}) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.8,
    ),
    child: SingleChildScrollView(
      key: const ValueKey('category-picker-sheet'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(AppLocalizations.of(context).categoryPickerTitle),
          _CategoryGrid(
            categories: categories,
            selectedId: selectedId,
            onSelected: (id) => Navigator.of(context).pop(id),
          ),
        ],
      ),
    ),
  ),
);

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    this.rows,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  /// Rows to show before the "all" tile takes the last place; all when null.
  final int? rows;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Fewer, wider tiles as the text grows.
        final minWidth = MediaQuery.textScalerOf(context).scale(76);
        final fitting = (constraints.maxWidth / minWidth).floor();
        // A wide form has room to spare, so names need not break mid-word.
        final columns = fitting <= 4
            ? math.max(fitting, 2)
            : (fitting * 76 / 96).floor().clamp(4, 8);
        final width = (constraints.maxWidth / columns).floorToDouble();
        final places = rows == null ? categories.length : rows! * columns;
        final overflows = categories.length > places;
        final shown = overflows
            ? categories.take(places - 1).toList()
            : [...categories];
        // The current choice is always in sight.
        final selected = categories
            .where((category) => category.id == selectedId)
            .firstOrNull;
        if (selected != null && !shown.contains(selected)) {
          shown[shown.length - 1] = selected;
        }
        return Wrap(
          children: [
            for (final category in shown)
              SizedBox(
                key: ValueKey('category-tile-${category.id}'),
                width: width,
                child: _CategoryTile(
                  label: localizedCategoryName(l10n, category),
                  icon: categoryIconFor(category.iconKey),
                  color: Color(category.colorValue),
                  selected: category.id == selectedId,
                  onTap: () => onSelected(category.id),
                ),
              ),
            if (overflows)
              SizedBox(
                key: const ValueKey('category-show-all'),
                width: width,
                child: _CategoryTile(
                  label: l10n.categoryPickerAll,
                  icon: Icons.apps,
                  color: Theme.of(context).colorScheme.outline,
                  selected: null,
                  onTap: () async {
                    final id = await showCategoryPicker(
                      context,
                      categories: categories,
                      selectedId: selectedId,
                    );
                    if (id != null) {
                      onSelected(id);
                    }
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;

  /// Null for a tile that is a button and not a choice.
  final bool? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final chosen = selected ?? false;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: selected == null ? null : true,
      child: InkWell(
        borderRadius: AppRadii.control,
        onTap: () {
          AppFeedback.instance.play(FeedbackCue.selection);
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxs),
          child: Column(
            children: [
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppDurations.fast,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: AppRadii.card,
                  border: Border.all(
                    width: 2,
                    color: chosen ? scheme.primary : Colors.transparent,
                  ),
                ),
                child: IconBadge(icon: icon, color: color),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: chosen ? scheme.primary : scheme.onSurface,
                  fontWeight: chosen ? FontWeight.w700 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

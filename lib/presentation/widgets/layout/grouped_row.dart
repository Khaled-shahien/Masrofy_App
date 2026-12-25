import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';

/// One row of a list that reads as a single card.
///
/// Rows stay separate widgets so a long list remains lazy: the first row
/// rounds the top, the last one the bottom, and the rest are joined by an
/// inset divider.
class GroupedRow extends StatelessWidget {
  const GroupedRow({
    required this.child,
    required this.isFirst,
    required this.isLast,
    this.dividerIndent = 68,
    super.key,
  });

  final Widget child;
  final bool isFirst;
  final bool isLast;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(AppRadii.lg);
    return Material(
      color: Theme.of(context).cardTheme.color,
      clipBehavior: isFirst || isLast ? Clip.antiAlias : Clip.none,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? radius : Radius.zero,
        bottom: isLast ? radius : Radius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          child,
          if (!isLast)
            Divider(
              height: 1,
              indent: dividerIndent,
              endIndent: AppSpacing.md,
            ),
        ],
      ),
    );
  }
}

/// A short, non-lazy group of rows in one card.
class GroupedCard extends StatelessWidget {
  const GroupedCard({
    required this.children,
    this.dividerIndent = 68,
    super.key,
  });

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (index, child) in children.indexed)
        GroupedRow(
          isFirst: index == 0,
          isLast: index == children.length - 1,
          dividerIndent: dividerIndent,
          child: child,
        ),
    ],
  );
}

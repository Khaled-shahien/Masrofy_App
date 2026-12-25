import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Opens a form as a bottom sheet that does not lose typed text by accident:
/// once something was typed, Back, a tap outside and the close button ask
/// before they close it. Forms report typing with [UnsavedChanges.mark].
///
/// The sheet cannot be dragged away, because Flutter closes a dragged sheet
/// without asking. Forms show a [SheetTitle] with a close button instead.
Future<T?> showFormSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  enableDrag: false,
  showDragHandle: false,
  builder: (context) => UnsavedChanges(
    child: Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: builder(context),
    ),
  ),
);

/// Asks before a route with typed but unsaved text is closed.
class UnsavedChanges extends StatefulWidget {
  const UnsavedChanges({required this.child, super.key});

  final Widget child;

  /// Reports that the user typed something. Does nothing outside a form
  /// sheet, so a form can be used elsewhere too.
  static void mark(BuildContext context) => context
      .getInheritedWidgetOfExactType<_UnsavedChangesScope>()
      ?.state
      ._mark();

  /// Whether [context] is inside a form sheet.
  static bool guards(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_UnsavedChangesScope>() != null;

  @override
  State<UnsavedChanges> createState() => _UnsavedChangesState();
}

class _UnsavedChangesState extends State<UnsavedChanges> {
  var _changed = false;
  var _asking = false;

  void _mark() {
    if (!_changed) {
      setState(() => _changed = true);
    }
  }

  Future<void> _ask() async {
    if (_asking) {
      return;
    }
    _asking = true;
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardEntryTitle),
        content: Text(l10n.discardEntryBody),
        actions: [
          TextButton(
            key: const ValueKey('discard-entry-button'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.discardEntryConfirm),
          ),
          FilledButton(
            key: const ValueKey('keep-editing-button'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.discardEntryCancel),
          ),
        ],
      ),
    );
    _asking = false;
    if ((discard ?? false) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_changed,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) {
        unawaited(_ask());
      }
    },
    child: _UnsavedChangesScope(state: this, child: widget.child),
  );
}

class _UnsavedChangesScope extends InheritedWidget {
  const _UnsavedChangesScope({required this.state, required super.child});

  final _UnsavedChangesState state;

  @override
  bool updateShouldNotify(_UnsavedChangesScope oldWidget) => false;
}

/// The heading of a sheet, with a close button in a form sheet.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
    );
    if (!UnsavedChanges.guards(context)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: title,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: title),
          const SheetCloseButton(),
        ],
      ),
    );
  }
}

/// Closes the sheet, asking first when something was typed.
class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('sheet-close-button'),
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    onPressed: () => Navigator.of(context).maybePop(),
    icon: const Icon(Icons.close),
  );
}

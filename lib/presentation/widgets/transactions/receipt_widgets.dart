import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../data/receipts/receipt_service.dart';
import '../../../data/receipts/receipt_store.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../feedback/inline_error.dart';

/// The receipt service above [context], or `null` where receipts are not
/// available (web, or a test tree without it).
ReceiptService? receiptServiceOf(BuildContext context) {
  try {
    final service = context.read<ReceiptService>();
    return service.isSupported ? service : null;
  } on ProviderNotFoundException {
    return null;
  }
}

/// Add, replace or remove the receipt photo of a transaction being edited.
class ReceiptField extends StatefulWidget {
  const ReceiptField({
    required this.service,
    required this.receiptId,
    required this.onChanged,
    super.key,
  });

  final ReceiptService service;
  final String? receiptId;
  final ValueChanged<String?> onChanged;

  @override
  State<ReceiptField> createState() => _ReceiptFieldState();
}

class _ReceiptFieldState extends State<ReceiptField> {
  var _busy = false;
  String? _error;

  Future<void> _pick() async {
    final l10n = AppLocalizations.of(context);
    final source = await showModalBottomSheet<ReceiptSource>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('receipt-source-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.receiptTakePhoto),
              onTap: () => Navigator.of(sheetContext).pop(ReceiptSource.camera),
            ),
            ListTile(
              key: const ValueKey('receipt-source-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.receiptChoosePhoto),
              onTap: () =>
                  Navigator.of(sheetContext).pop(ReceiptSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await widget.service.pickAndStore(source);
      if (id != null) {
        widget.onChanged(id);
      }
    } on ReceiptTooLargeException {
      _error = l10n.receiptTooLarge;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('receipts', error, stackTrace: stackTrace);
      _error = l10n.receiptSaveFailed;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_buildField(context), InlineError(_error)],
    );
  }

  Widget _buildField(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = widget.receiptId;
    if (id == null) {
      return OutlinedButton.icon(
        key: const ValueKey('receipt-add-button'),
        onPressed: _busy ? null : _pick,
        icon: _busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.receipt_long_outlined),
        label: Text(l10n.receiptAdd),
      );
    }
    return Row(
      children: [
        ReceiptThumbnail(service: widget.service, receiptId: id),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              TextButton.icon(
                key: const ValueKey('receipt-replace-button'),
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.autorenew),
                label: Text(l10n.receiptReplace),
              ),
              TextButton.icon(
                key: const ValueKey('receipt-remove-button'),
                onPressed: _busy ? null : () => widget.onChanged(null),
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.receiptRemove),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A small preview that opens the full photo.
class ReceiptThumbnail extends StatefulWidget {
  const ReceiptThumbnail({
    required this.service,
    required this.receiptId,
    this.size = 72,
    super.key,
  });

  final ReceiptService service;
  final String receiptId;
  final double size;

  @override
  State<ReceiptThumbnail> createState() => _ReceiptThumbnailState();
}

class _ReceiptThumbnailState extends State<ReceiptThumbnail> {
  /// Read once: reading in `build` decrypted the photo again on every
  /// keystroke in the form around it.
  late Future<Uint8List?> _photo = widget.service.read(widget.receiptId);

  @override
  void didUpdateWidget(ReceiptThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.receiptId != widget.receiptId) {
      _photo = widget.service.read(widget.receiptId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = widget.size;
    return FutureBuilder<Uint8List?>(
      future: _photo,
      builder: (context, snapshot) {
        final scheme = Theme.of(context).colorScheme;
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox.square(
            dimension: size,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_not_supported_outlined, color: scheme.outline),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  l10n.receiptNotOnDevice,
                  key: const ValueKey('receipt-missing'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        }
        return Semantics(
          button: true,
          label: l10n.receiptOpen,
          excludeSemantics: true,
          child: InkWell(
            key: const ValueKey('receipt-thumbnail'),
            borderRadius: BorderRadius.circular(AppRadii.sm),
            onTap: () => _openViewer(context, bytes),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: Image.memory(
                bytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * 3).round(),
                errorBuilder: (_, _, _) => SizedBox.square(
                  dimension: size,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: scheme.outline,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openViewer(BuildContext context, Uint8List bytes) {
    final l10n = AppLocalizations.of(context);
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(l10n.receiptTitle),
          ),
          body: SafeArea(
            child: InteractiveViewer(
              key: const ValueKey('receipt-viewer'),
              maxScale: 5,
              child: Center(child: Image.memory(bytes)),
            ),
          ),
        ),
      ),
    );
  }
}

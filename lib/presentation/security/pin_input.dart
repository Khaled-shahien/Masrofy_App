import 'package:flutter/services.dart';

import '../../core/security/app_lock_service.dart';

/// Input formatters for PIN fields: ASCII, Arabic-Indic and Extended
/// Arabic-Indic digits only, at most 8 characters.
final List<TextInputFormatter> pinInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
  LengthLimitingTextInputFormatter(AppLockService.maxPinLength),
];

/// Whether [raw] is an acceptable PIN after digit normalization.
bool isValidPinInput(String raw) => AppLockService.isValidPin(raw);

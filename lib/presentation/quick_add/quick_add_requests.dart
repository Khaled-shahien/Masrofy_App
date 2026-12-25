import 'package:flutter/foundation.dart';

import '../widgets/transactions/add_transaction_sheet.dart';

/// Requests from outside the app to open the add sheet: the daily reminder,
/// a launcher shortcut or the home-screen widget.
///
/// A request made before the shell is on screen (cold start, app lock,
/// first-run pages) waits until the shell takes it.
class QuickAddRequests extends ChangeNotifier {
  TransactionEntryMode? _pending;

  void request([TransactionEntryMode mode = TransactionEntryMode.expense]) {
    _pending = mode;
    notifyListeners();
  }

  /// The waiting request, once.
  TransactionEntryMode? take() {
    final pending = _pending;
    _pending = null;
    return pending;
  }
}

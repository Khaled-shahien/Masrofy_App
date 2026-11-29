import 'dart:async';

import 'package:flutter/widgets.dart';

import 'bill_reminder_sync.dart';

/// Triggers [BillReminderSync.sync] on app start, on every return to the
/// foreground (the reliability backbone — boot receivers and OEM survival
/// are best effort), and, debounced, whenever bills, payments or reminder
/// settings change.
class BillReminderCoordinator with WidgetsBindingObserver {
  BillReminderCoordinator({
    required BillReminderSync sync,
    required List<Stream<Object?>> changes,
    Duration debounce = const Duration(milliseconds: 800),
  }) : _sync = sync,
       _changes = changes,
       _debounce = debounce;

  final BillReminderSync _sync;
  final List<Stream<Object?>> _changes;
  final Duration _debounce;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Timer? _timer;
  bool _started = false;

  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    for (final stream in _changes) {
      _subscriptions.add(
        stream.listen((_) => _schedule(), onError: (Object _) {}),
      );
    }
    await _sync.sync();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(_debounce, () => unawaited(_sync.sync()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_sync.sync());
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _started = false;
  }
}

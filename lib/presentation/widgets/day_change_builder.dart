import 'dart:async';

import 'package:flutter/widgets.dart';

/// Rebuilds when the day changes: at midnight while the app is open, or when
/// it returns to the foreground on a different day.
///
/// "Today", "due in 3 days" and "this month" are computed while building, so
/// an app left open overnight kept showing yesterday's answers.
class DayChangeBuilder extends StatefulWidget {
  const DayChangeBuilder({
    required this.builder,
    this.onDayChanged,
    this.now = DateTime.now,
    super.key,
  });

  /// [today] is midnight of the current day.
  final Widget Function(BuildContext context, DateTime today) builder;

  /// Lets cubits recompute what they derived from the old date.
  final void Function(BuildContext context, DateTime previousDay)? onDayChanged;
  final DateTime Function() now;

  @override
  State<DayChangeBuilder> createState() => _DayChangeBuilderState();
}

class _DayChangeBuilderState extends State<DayChangeBuilder> {
  late DateTime _today = _day();
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  DateTime _day() {
    final now = widget.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    _waitForMidnight();
  }

  void _waitForMidnight() {
    final now = widget.now();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _midnight?.cancel();
    // A second late, so an early timer cannot land on the old day.
    _midnight = Timer(
      nextDay.difference(now) + const Duration(seconds: 1),
      _check,
    );
  }

  void _check() {
    // Timers pause in the background and the clock may have been changed.
    _waitForMidnight();
    final today = _day();
    if (today == _today) {
      return;
    }
    final previous = _today;
    setState(() => _today = today);
    widget.onDayChanged?.call(context, previous);
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _today);
}

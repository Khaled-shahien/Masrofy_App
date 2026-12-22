import 'package:flutter/widgets.dart';

/// Rebuilds when the app returns to the foreground on a different day.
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

  DateTime _day() {
    final now = widget.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  void _check() {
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
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _today);
}

import 'package:flutter/widgets.dart';

/// The end of a list row: as wide as its content, but never so wide that a
/// long amount or large text squeezes out the title beside it.
class TrailingSlot extends StatelessWidget {
  const TrailingSlot({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * 0.42,
    ),
    child: child,
  );
}

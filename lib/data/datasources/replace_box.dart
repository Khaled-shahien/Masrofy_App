import 'package:hive_ce/hive.dart';

/// Makes [box] hold exactly [entries].
///
/// Writes the new entries before removing the old ones, so if the app is
/// killed half-way (a restore can take seconds) the box holds at worst too
/// much, never nothing. `clear()` followed by `putAll()` could lose
/// everything in between.
Future<void> replaceBoxContents(
  Box<String> box,
  Map<String, String> entries,
) async {
  final stale = [
    for (final key in box.keys)
      if (!entries.containsKey(key)) key,
  ];
  await box.putAll(entries);
  await box.deleteAll(stale);
}

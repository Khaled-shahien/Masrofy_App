import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';

/// Whether the first-run tour was seen (device-local, not in backups).
abstract interface class GuidedTourStore {
  bool get seen;

  Future<void> saveSeen({required bool seen});
}

class HiveGuidedTourStore implements GuidedTourStore {
  HiveGuidedTourStore(this._box);

  static const _key = 'guidedTourSeen';

  final Box<String> _box;

  @override
  bool get seen => _box.get(_key) == 'true';

  @override
  Future<void> saveSeen({required bool seen}) =>
      _box.put(_key, seen.toString());
}

/// Tests and tools default to "seen" so the tour never covers their UI.
class InMemoryGuidedTourStore implements GuidedTourStore {
  InMemoryGuidedTourStore({this.seen = true});

  @override
  bool seen;

  @override
  Future<void> saveSeen({required bool seen}) async => this.seen = seen;
}

/// Decides when the tour runs (DECISIONS D-042): once after onboarding,
/// and again whenever the user asks from Settings.
class GuidedTourController extends ChangeNotifier {
  GuidedTourController(this._store);

  final GuidedTourStore _store;
  bool _running = false;

  /// True while the tour should start (not seen, or a replay was asked).
  bool get shouldStart => !_running && !_store.seen;

  /// Called by the shell when it shows the tour.
  void started() => _running = true;

  Future<void> finished() async {
    _running = false;
    await _store.saveSeen(seen: true);
    notifyListeners();
  }

  /// From Settings: show the tour again on the main screen.
  Future<void> replay() async {
    await _store.saveSeen(seen: false);
    notifyListeners();
  }
}

/// Generic local persistence for feature records identified by a string ID.
///
/// Used by the accounts, movements, debts, goals and recurring-payment
/// features so each does not need its own data source (PHASE_03_ARCHITECTURE).
abstract interface class RecordStore<T> {
  /// Emits the full record list now and after every change.
  Stream<List<T>> watchAll();

  /// Returns all records.
  Future<List<T>> getAll();

  /// Inserts or replaces [record].
  Future<void> save(T record);

  /// Inserts or replaces several records in one write.
  Future<void> saveAll(Iterable<T> records);

  /// Removes the record with [id]; a missing ID is a no-op.
  Future<void> delete(String id);

  /// Replaces every record (backup restore and data reset).
  Future<void> replaceAll(Iterable<T> records);
}

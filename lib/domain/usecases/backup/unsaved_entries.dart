import '../../entities/financial_transaction.dart';

/// Fewer entries than this can be typed again; no reminder for them.
const unsavedEntriesMinimum = 10;

/// How long after a backup the next one is suggested.
const backupInterval = Duration(days: 30);

/// A first backup is suggested sooner: until then nothing is saved at all.
const firstBackupAfter = Duration(days: 7);

/// How long "Later" keeps the reminder away.
const backupSnooze = Duration(days: 14);

/// The number of transactions that exist only on this phone, when it is time
/// to suggest a backup; otherwise `null`.
int? unsavedEntriesToBackUp(
  Iterable<FinancialTransaction> transactions, {
  required DateTime? lastBackupAt,
  required DateTime? snoozedUntil,
  required DateTime now,
}) {
  if (snoozedUntil != null && now.isBefore(snoozedUntil)) {
    return null;
  }
  var unsaved = 0;
  DateTime? oldest;
  for (final transaction in transactions) {
    if (lastBackupAt != null && !transaction.updatedAt.isAfter(lastBackupAt)) {
      continue;
    }
    unsaved++;
    if (oldest == null || transaction.createdAt.isBefore(oldest)) {
      oldest = transaction.createdAt;
    }
  }
  if (unsaved < unsavedEntriesMinimum) {
    return null;
  }
  final due = lastBackupAt != null
      ? lastBackupAt.add(backupInterval)
      : oldest!.add(firstBackupAfter);
  return now.isBefore(due) ? null : unsaved;
}

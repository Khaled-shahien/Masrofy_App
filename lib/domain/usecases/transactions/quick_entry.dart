import 'package:equatable/equatable.dart';

import '../../../core/text/fold_text.dart';
import '../../entities/account.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';
import 'quick_entry_keywords.dart';

/// What was understood from one typed line such as `قهوة ٤٥ كاش امبارح`.
/// Anything not found is null and left for the user to fill in.
class QuickEntry extends Equatable {
  const QuickEntry({
    this.amount,
    this.type,
    this.categoryId,
    this.accountId,
    this.date,
    this.note,
  });

  final Money? amount;
  final TransactionType? type;
  final String? categoryId;
  final String? accountId;
  final DateTime? date;

  /// The words that were not an amount, a day or an account.
  final String? note;

  @override
  List<Object?> get props => [amount, type, categoryId, accountId, date, note];
}

/// The user's own names a line is matched against.
class QuickEntryVocabulary {
  QuickEntryVocabulary({
    required Iterable<QuickEntryCategory> categories,
    required Iterable<QuickEntryAccount> accounts,
    this.learned = const {},
  }) : _types = {for (final c in categories) c.id: c.type} {
    for (final category in categories) {
      for (final name in category.names.map((n) => foldText(n).trim())) {
        (_categoryWords[name] ??= {}).add(category.id);
        // "جيم" finds a category called "الجيم".
        if (name.startsWith('ال') && name.length > 4) {
          (_categoryWords[name.substring(2)] ??= {}).add(category.id);
        }
      }
      for (final word in quickEntryKeywords[category.id] ?? const <String>[]) {
        _keywords[word] = category.id;
      }
    }
    final firstWords = <String, Set<String>>{};
    for (final account in accounts) {
      for (final name in account.names.map((n) => foldText(n).trim())) {
        (_accountWords[name] ??= {}).add(account.id);
        final first = name.split(_spaces).first;
        if (first != name && first.length >= 4) {
          (firstWords[first] ??= {}).add(account.id);
        }
      }
    }
    // "فودافون" is enough for "فودافون كاش" when nothing else claims it.
    for (final MapEntry(key: word, value: ids) in firstWords.entries) {
      if (!_categoryWords.containsKey(word) && !_keywords.containsKey(word)) {
        _accountWords.putIfAbsent(word, () => ids);
      }
    }
  }

  /// Category by folded note, from [learnedCategories].
  final Map<String, String> learned;
  final Map<String, TransactionType> _types;
  final Map<String, Set<String>> _categoryWords = {};
  final Map<String, String> _keywords = {};
  final Map<String, Set<String>> _accountWords = {};
}

typedef QuickEntryCategory = ({
  String id,
  TransactionType type,
  List<String> names,
});

typedef QuickEntryAccount = ({String id, List<String> names});

/// Everyday words for a kind of account, for lines that do not use the
/// account's own name.
const quickEntryAccountAliases = <AccountKind, List<String>>{
  AccountKind.cash: ['كاش', 'نقدي', 'cash'],
  AccountKind.debitCard: ['كارت', 'card'],
  AccountKind.creditCard: ['فيزا', 'visa', 'credit card'],
};

/// The category last used for each note, by folded note text.
///
/// Splits are skipped: one note stands for several categories there.
Map<String, String> learnedCategories(
  Iterable<FinancialTransaction> transactions,
) {
  final latest = <String, FinancialTransaction>{};
  for (final transaction in transactions) {
    final note = transaction.note;
    if (note == null || transaction.isSplit) {
      continue;
    }
    final key = foldText(note).trim();
    if (key.isEmpty) {
      continue;
    }
    final known = latest[key];
    if (known == null || known.date.isBefore(transaction.date)) {
      latest[key] = transaction;
    }
  }
  return {
    for (final MapEntry(:key, :value) in latest.entries) key: value.categoryId,
  };
}

final _spaces = RegExp(r'\s+');
final _dayMonth = RegExp(r'^(\d{1,2})/(\d{1,2})$');
final _number = RegExp(r'^(?:ب|ـ|\+)*([\d.,٫٬]*\d)(.*)$');

const _currency = {
  'ج', 'جم', 'ج.م', 'ج.م.', 'جنيه', 'جنيها', 'جنيهات', //
  'egp', 'le', 'l.e', 'l.e.', 'pound', 'pounds',
};
const _thousand = {'الف', 'الاف', 'k'};
const _million = {'مليون', 'm'};
const _incomeWords = {
  'قبضت', 'استلمت', 'جالي', 'جاني', 'دخل', 'ايراد', //
  'received', 'earned', 'income',
};
const _beforeAccount = {
  'من', 'علي', 'في', 'ب', 'from', 'on', 'via', 'using', 'with', 'by', //
};
const _dayWords = {
  'النهارده': 0, 'انهارده': 0, 'اليوم': 0, 'today': 0, //
  'امبارح': 1, 'البارح': 1, 'امس': 1, 'yesterday': 1,
};
const _weekdays = {
  'الاتنين': DateTime.monday,
  'الاثنين': DateTime.monday,
  'monday': DateTime.monday,
  'التلات': DateTime.tuesday,
  'الثلاثاء': DateTime.tuesday,
  'tuesday': DateTime.tuesday,
  'الاربع': DateTime.wednesday,
  'الاربعاء': DateTime.wednesday,
  'wednesday': DateTime.wednesday,
  'الخميس': DateTime.thursday,
  'thursday': DateTime.thursday,
  'الجمعه': DateTime.friday,
  'friday': DateTime.friday,
  'السبت': DateTime.saturday,
  'saturday': DateTime.saturday,
  'الاحد': DateTime.sunday,
  'sunday': DateTime.sunday,
};

/// Reads one line of everyday Arabic or English into a [QuickEntry].
///
/// Works on the device with fixed rules, so the same line always gives the
/// same result. The caller shows the result before saving, which is why an
/// uncertain word is left in the note instead of being guessed at.
QuickEntry parseQuickEntry(
  String line, {
  required QuickEntryVocabulary vocabulary,
  required DateTime now,
}) {
  final words = _Words(line);
  final date = _takeDate(words, DateTime(now.year, now.month, now.day));
  final amount = _takeAmount(words);
  final accountId = _takeAccount(words, vocabulary);
  final says = words.takeAny(_incomeWords) || line.trimLeft().startsWith('+')
      ? TransactionType.income
      : null;

  final note = words.rest;
  final categoryId = _categoryOf(words, vocabulary, says);
  final onlyCategoryName =
      categoryId != null &&
      (vocabulary._categoryWords[foldText(note)]?.contains(categoryId) ??
          false);
  return QuickEntry(
    amount: amount,
    type: says ?? vocabulary._types[categoryId],
    categoryId: categoryId,
    accountId: accountId,
    date: date,
    // "مواصلات 20" needs no note repeating the category.
    note: note.isEmpty || onlyCategoryName ? null : note,
  );
}

/// The words of a line; understood ones are taken out one by one.
class _Words {
  _Words(String line)
    : _original = [
        for (final word in line.trim().split(_spaces))
          if (word.isNotEmpty) word,
      ] {
    folded = [for (final word in _original) foldText(word)];
  }

  final List<String> _original;
  late final List<String> folded;

  int get length => folded.length;
  String get rest => _original.join(' ');

  void remove(int start, int end) {
    _original.removeRange(start, end);
    folded.removeRange(start, end);
  }

  bool takeAny(Set<String> words) {
    final index = folded.indexWhere(words.contains);
    if (index < 0) {
      return false;
    }
    remove(index, index + 1);
    return true;
  }

  /// Longest run of words for which [match] finds something, with where it
  /// starts and ends.
  (int, int, T)? longest<T extends Object>(T? Function(String phrase) match) {
    for (var size = length; size > 0; size--) {
      for (var start = 0; start + size <= length; start++) {
        final phrase = folded.sublist(start, start + size).join(' ');
        for (final form in _forms(phrase)) {
          if (match(form) case final found?) {
            return (start, start + size, found);
          }
        }
      }
    }
    return null;
  }
}

/// [phrase] as typed, then without the short words Arabic joins to a noun:
/// بالكاش → كاش, القهوة → قهوة.
Iterable<String> _forms(String phrase) sync* {
  yield phrase;
  for (final prefix in const ['بال', 'لل', 'ال', 'ب', 'ل']) {
    if (phrase.startsWith(prefix) && phrase.length >= prefix.length + 3) {
      yield phrase.substring(prefix.length);
    }
  }
}

DateTime? _takeDate(_Words words, DateTime today) {
  DateTime daysAgo(int days) =>
      DateTime(today.year, today.month, today.day - days);
  final folded = words.folded;
  for (var i = 0; i < folded.length; i++) {
    final word = folded[i];
    final next = i + 1 < folded.length ? folded[i + 1] : '';
    final afterNext = i + 2 < folded.length ? folded[i + 2] : '';
    if ((word == 'اول' || word == 'اولت') && (_dayWords[next] ?? 0) == 1) {
      words.remove(i, i + 2);
      return daysAgo(2);
    }
    if (word == 'من' && next == 'يومين') {
      words.remove(i, i + 2);
      return daysAgo(2);
    }
    // "من 3 ايام" and "3 days ago"; the number is not the amount.
    final (count, isCount) = switch ((word, next, afterNext)) {
      ('من', final n, 'ايام' || 'يوم') => (int.tryParse(n), true),
      (final n, 'days' || 'day', 'ago') => (int.tryParse(n), true),
      _ => (null, false),
    };
    if (isCount && count != null && count > 0 && count <= 366) {
      words.remove(i, i + 3);
      return daysAgo(count);
    }
    if (_dayWords[word] case final days?) {
      words.remove(i, i + 1);
      return daysAgo(days);
    }
    if (_weekdays[word] case final weekday?) {
      final before = i > 0 ? folded[i - 1] : '';
      final joined = const {'يوم', 'on', 'last'}.contains(before);
      words.remove(joined ? i - 1 : i, i + 1);
      return daysAgo((today.weekday - weekday) % 7);
    }
    if (_dayMonth.firstMatch(word) case final match?) {
      final day = int.parse(match[1]!);
      final month = int.parse(match[2]!);
      var date = DateTime(today.year, month, day);
      if (month < 1 || month > 12 || date.month != month || day < 1) {
        continue; // Not a day: "50/50" stays in the note.
      }
      if (date.isAfter(today)) {
        date = DateTime(today.year - 1, month, day);
      }
      words.remove(i, i + 1);
      return date;
    }
  }
  return null;
}

/// The amount with its currency word, or else the largest number: in
/// "2 قهوة 90" the small number is how many.
Money? _takeAmount(_Words words) {
  (int start, int end, Money amount, bool named)? best;
  for (var i = 0; i < words.length; i++) {
    final match = _number.firstMatch(words.folded[i]);
    if (match == null) {
      continue;
    }
    final value = Money.tryParse(match[1]);
    if (value == null) {
      continue;
    }
    var suffix = match[2]!;
    var end = i + 1;
    if (suffix.isEmpty && end < words.length) {
      final next = words.folded[end];
      if (_scaleOf(next) > 1) {
        suffix = next;
        end++;
      }
    }
    final scale = _scaleOf(suffix);
    if (suffix.isNotEmpty && scale == 1 && !_currency.contains(suffix)) {
      continue; // "7up" is a drink.
    }
    var named = _currency.contains(suffix);
    if (!named && end < words.length && _currency.contains(words.folded[end])) {
      named = true;
      end++;
    }
    final amount = Money.minor(value.minorUnits * scale);
    if (amount < Money.minInput || amount > Money.maxInput) {
      continue;
    }
    if (best == null ||
        (named && !best.$4) ||
        (named == best.$4 && amount > best.$3)) {
      best = (i, end, amount, named);
    }
  }
  if (best == null) {
    return null;
  }
  words.remove(best.$1, best.$2);
  return best.$3;
}

int _scaleOf(String word) => _thousand.contains(word)
    ? 1000
    : _million.contains(word)
    ? 1000000
    : 1;

String? _takeAccount(_Words words, QuickEntryVocabulary vocabulary) {
  final found = words.longest(
    (phrase) => switch (vocabulary._accountWords[phrase]) {
      final ids? when ids.length == 1 => ids.single,
      _ => null,
    },
  );
  if (found == null) {
    return null;
  }
  final (start, end, id) = found;
  final joined = start > 0 && _beforeAccount.contains(words.folded[start - 1]);
  words.remove(joined ? start - 1 : start, end);
  return id;
}

String? _categoryOf(
  _Words words,
  QuickEntryVocabulary vocabulary,
  TransactionType? type,
) {
  bool fits(String id) {
    final known = vocabulary._types[id];
    return known != null && (type == null || known == type);
  }

  String? one(Iterable<String>? ids) {
    final fitting = ids?.where(fits).toList();
    return fitting?.length == 1 ? fitting!.single : null;
  }

  // What the user chose before for the same words, then their own category
  // names, then everyday words.
  for (final lookup in <String? Function(String phrase)>[
    (phrase) => one([?vocabulary.learned[phrase]]),
    (phrase) => one(vocabulary._categoryWords[phrase]),
    (phrase) => one([?vocabulary._keywords[phrase]]),
  ]) {
    if (words.longest(lookup) case (_, _, final id)) {
      return id;
    }
  }
  return null;
}

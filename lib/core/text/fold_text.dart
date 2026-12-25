/// [input] reduced to what matters when comparing typed words: lower case,
/// ASCII digits, no vowel marks, and one form for the Arabic letters people
/// type interchangeably (أ/إ/آ → ا, ة → ه, ى → ي).
///
/// For comparing only; never store or show the result. One pass without
/// regular expressions: search folds every record on every keystroke.
String foldText(String input) {
  final lower = input.toLowerCase();
  List<int>? changed;
  for (var i = 0; i < lower.length; i++) {
    final unit = lower.codeUnitAt(i);
    final folded = unit < 0x0610 ? unit : _fold(unit);
    if (folded == unit) {
      changed?.add(unit);
      continue;
    }
    changed ??= lower.codeUnits.sublist(0, i);
    if (folded != _dropped) {
      changed.add(folded);
    }
  }
  return changed == null ? lower : String.fromCharCodes(changed);
}

const _dropped = -1;
const _asciiZero = 0x30;

int _fold(int unit) => switch (unit) {
  0x0622 || 0x0623 || 0x0625 || 0x0671 => 0x0627, // آ أ إ ٱ → ا
  0x0629 => 0x0647, // ة → ه
  0x0649 => 0x064A, // ى → ي
  >= 0x0660 && <= 0x0669 => unit - 0x0660 + _asciiZero, // ٠–٩
  >= 0x06F0 && <= 0x06F9 => unit - 0x06F0 + _asciiZero, // ۰–۹
  // Vowel marks, tatweel and invisible direction marks.
  >= 0x0610 && <= 0x061A ||
  >= 0x064B && <= 0x065F ||
  0x0670 ||
  0x0640 ||
  0x200E ||
  0x200F => _dropped,
  _ => unit,
};

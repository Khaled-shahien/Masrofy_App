import 'dart:convert';
import 'dart:typed_data';

/// Why a CSV file could not be read at all.
enum CsvReadFailure { notText, empty, tooManyRows, unterminatedQuote }

class CsvReadException implements Exception {
  const CsvReadException(this.failure);

  final CsvReadFailure failure;

  @override
  String toString() => 'CsvReadException($failure)';
}

/// A parsed CSV file: rows of raw cell text, nothing interpreted yet.
class CsvTable {
  const CsvTable({required this.rows, required this.delimiter});

  /// Largest number of data rows accepted (PHASE_01 S-5).
  static const maxRows = 5000;

  final List<List<String>> rows;
  final String delimiter;

  int get columnCount =>
      rows.fold(0, (max, row) => row.length > max ? row.length : max);

  /// Decodes UTF-8 (with or without BOM) and parses RFC 4180 CSV.
  ///
  /// The delimiter is detected from the first line (`,`, `;` or tab).
  /// Quoted fields may contain delimiters, `""` escapes and line breaks.
  /// Blank lines are dropped.
  static CsvTable parse(Uint8List bytes) {
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const CsvReadException(CsvReadFailure.notText);
    }
    if (text.contains('\u0000')) {
      throw const CsvReadException(CsvReadFailure.notText);
    }
    return parseText(text);
  }

  static CsvTable parseText(String input) {
    final text = input.startsWith('﻿') ? input.substring(1) : input;
    final delimiter = _detectDelimiter(text);
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;
    var i = 0;

    void endRow() {
      row.add(cell.toString());
      cell.clear();
      if (!(row.length == 1 && row.single.trim().isEmpty)) {
        if (rows.length > maxRows) {
          throw const CsvReadException(CsvReadFailure.tooManyRows);
        }
        rows.add(row);
      }
      row = <String>[];
    }

    while (i < text.length) {
      final char = text[i];
      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i += 2;
            continue;
          }
          inQuotes = false;
        } else {
          cell.write(char);
        }
        i++;
        continue;
      }
      if (char == '"' && cell.toString().trim().isEmpty) {
        cell.clear();
        inQuotes = true;
      } else if (char == delimiter) {
        row.add(cell.toString());
        cell.clear();
      } else if (char == '\r' || char == '\n') {
        endRow();
        if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
          i++;
        }
      } else {
        cell.write(char);
      }
      i++;
    }
    if (inQuotes) {
      throw const CsvReadException(CsvReadFailure.unterminatedQuote);
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      endRow();
    }
    if (rows.isEmpty) {
      throw const CsvReadException(CsvReadFailure.empty);
    }
    return CsvTable(
      rows: List<List<String>>.unmodifiable([
        for (final r in rows) List<String>.unmodifiable(r),
      ]),
      delimiter: delimiter,
    );
  }

  /// Picks the candidate that appears most often outside quotes on the
  /// first line; `,` when none appears.
  static String _detectDelimiter(String text) {
    const candidates = [',', ';', '\t'];
    final counts = {for (final c in candidates) c: 0};
    var inQuotes = false;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (!inQuotes && (char == '\n' || char == '\r')) {
        break;
      } else if (!inQuotes && counts.containsKey(char)) {
        counts[char] = counts[char]! + 1;
      }
    }
    var best = ',';
    for (final c in candidates) {
      if (counts[c]! > counts[best]!) {
        best = c;
      }
    }
    return best;
  }
}

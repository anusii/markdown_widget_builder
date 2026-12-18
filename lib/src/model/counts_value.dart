/// The answer to a table of counts.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the MIT License (the "License").
///
/// License: https://choosealicense.com/licenses/mit/.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
///
/// Authors: Tony Chen

library;

/// The counts entered in a `%% Counts` table, and the rows added to it.
///
/// Counts are kept by row and column heading, so that they survive the
/// table being drawn again. A value is never changed: each change makes a
/// new one.

class CountsValue {
  /// Rows added to the table beyond those it is given, in the order added.

  final List<String> added;

  /// The counts above 0, by row and then by column heading.

  final Map<String, Map<String, int>> counts;

  /// Counts read from an answer that names columns by position rather than
  /// heading, by row and then by position. They are turned into [counts]
  /// once the table knows its columns.

  final Map<String, Map<int, int>> byPosition;

  const CountsValue({
    this.added = const [],
    this.counts = const {},
    this.byPosition = const {},
  });

  /// No counts and no rows added.

  static const CountsValue empty = CountsValue();

  /// Whether any count is above 0.

  bool get hasCounts =>
      counts.values.any((row) => row.values.any((count) => count > 0)) ||
      byPosition.values.any((row) => row.values.any((count) => count > 0));

  /// Whether there is nothing at all: no counts and no rows added.

  bool get isEmpty => !hasCounts && added.isEmpty;

  /// The sum of all counts.

  int get total => counts.values.fold(
    0,
    (sum, row) => sum + row.values.fold(0, (a, b) => a + b),
  );

  /// The count of [row] in [column], 0 if none.

  int countOf(String row, String column) => counts[row]?[column] ?? 0;

  /// Whether [row] has a count above 0 in any column.

  bool rowHasCounts(String row) =>
      counts[row]?.values.any((count) => count > 0) ?? false;

  /// This value with [row] given [count] in [column]. A count of 0 or less
  /// removes it.

  CountsValue withCount(String row, String column, int count) {
    final rows = {
      for (final MapEntry(:key, :value) in counts.entries) key: {...value},
    };
    final cells = rows.putIfAbsent(row, () => {});
    if (count > 0) {
      cells[column] = count;
    } else {
      cells.remove(column);
      if (cells.isEmpty) rows.remove(row);
    }
    return CountsValue(added: added, counts: rows, byPosition: byPosition);
  }

  /// This value with [row] added to the table.

  CountsValue withAdded(String row) => added.contains(row)
      ? this
      : CountsValue(
          added: [...added, row],
          counts: counts,
          byPosition: byPosition,
        );

  /// This value without the added [row] and its counts.

  CountsValue without(String row) => CountsValue(
    added: [
      for (final each in added)
        if (each != row) each,
    ],
    counts: {
      for (final MapEntry(:key, :value) in counts.entries)
        if (key != row) key: value,
    },
    byPosition: {
      for (final MapEntry(:key, :value) in byPosition.entries)
        if (key != row) key: value,
    },
  );

  /// This value with the counts kept by position given the [columns]
  /// headings, and any row they name that is not in [rows] added.

  CountsValue placed(List<String> rows, List<String> columns) {
    if (byPosition.isEmpty) return this;
    var value = CountsValue(added: added, counts: counts);
    for (final MapEntry(key: row, value: cells) in byPosition.entries) {
      if (!rows.contains(row)) value = value.withAdded(row);
      for (final MapEntry(key: position, value: count) in cells.entries) {
        if (position >= 0 && position < columns.length) {
          value = value.withCount(
            row,
            columns[position],
            value.countOf(row, columns[position]) + count,
          );
        }
      }
    }
    return value;
  }

  /// The value in [response], an answer as the output writes it:
  ///
  /// ```json
  /// {
  ///   "added": ["Emu"],
  ///   "counts": [{"row": "Galah", "column": "<25m", "count": 3}]
  /// }
  /// ```
  ///
  /// A count may give the position of its column, from 0, as `"index"`
  /// rather than its heading. Returns null when [response] is not a map.

  static CountsValue? fromResponse(Object? response) {
    if (response is! Map) return null;
    final added = <String>[
      for (final row in response['added'] as List? ?? const [])
        if ('$row'.trim().isNotEmpty) '$row'.trim(),
    ];
    final counts = <String, Map<String, int>>{};
    final byPosition = <String, Map<int, int>>{};
    for (final each in response['counts'] as List? ?? const []) {
      if (each is! Map) continue;
      final row = '${each['row'] ?? ''}'.trim();
      final count = switch (each['count']) {
        num number => number.toInt(),
        String text => int.tryParse(text.trim()) ?? 0,
        _ => 0,
      };
      if (row.isEmpty || count <= 0) continue;
      final column = each['column'];
      final index = each['index'];
      if (column != null && '$column'.trim().isNotEmpty) {
        final cells = counts.putIfAbsent(row, () => {});
        final heading = '$column'.trim();
        cells[heading] = (cells[heading] ?? 0) + count;
      } else if (index is num) {
        final cells = byPosition.putIfAbsent(row, () => {});
        cells[index.toInt()] = (cells[index.toInt()] ?? 0) + count;
      }
    }
    return CountsValue(added: added, counts: counts, byPosition: byPosition);
  }
}

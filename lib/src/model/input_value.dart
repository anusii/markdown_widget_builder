/// How input values are compared, written out and read from text.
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

import 'package:flutter/foundation.dart' show setEquals;

import 'package:markdown_widget_builder/src/model/input_type.dart';

// A text input holds a String, a slider a double, a radio group or dropdown
// a String?, a checkbox group a Set<String> and a calendar a DateTime?.

/// The JSON form of [value], or null when it is no answer.

Object? responseOf(Object? value) {
  return switch (value) {
    String text => text.trim().isEmpty ? null : text,
    Set<String> set => set.isEmpty ? null : set.toList(),
    DateTime date => formatDate(date),
    _ => value,
  };
}

/// [value] as text, as it is put into a `{name}` reference: a number without
/// a trailing `.0`, a date as YYYY-MM-DD, ticked options separated by `, `
/// and nothing for no value.

String valueText(Object? value) {
  return switch (value) {
    null => '',
    double number => formatNumber(number),
    Set<String> set => set.join(', '),
    DateTime date => formatDate(date),
    _ => value.toString(),
  };
}

/// Whether [a] and [b] are the same value. Sets are compared by content.

bool sameValue(Object? a, Object? b) {
  if (a is Set<String> && b is Set<String>) return setEquals(a, b);
  return a == b;
}

/// [date] as YYYY-MM-DD.

String formatDate(DateTime date) =>
    '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}';

/// The date in [text], written as YYYY-MM-DD, or null.

DateTime? parseDate(String text) {
  final match = _date.firstMatch(text.trim());
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);

  // Reject dates such as 2026-02-30, which DateTime quietly rolls over.

  return date.month == month && date.day == day ? date : null;
}

final RegExp _date = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$');

/// [value] without a trailing `.0`, e.g. `120` rather than `120.0`.

String formatNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// The value an input of [type] holds when given [text], wrapped in a
/// record so that a null value (no answer) differs from text that cannot
/// be read, for which the result is null.
///
/// Checkbox values are separated by commas. A slider needs a number and a
/// calendar a date written as YYYY-MM-DD; empty text clears any other input.

({Object? value})? valueFromText(InputType type, String text) {
  final trimmed = text.trim();
  switch (type) {
    case InputType.inputSL:
    case InputType.inputML:
      return (value: text);
    case InputType.radio:
    case InputType.dropdown:
      return (value: trimmed.isEmpty ? null : trimmed);
    case InputType.checkbox:
      return (
        value: {
          for (final part in trimmed.split(','))
            if (part.trim().isNotEmpty) part.trim(),
        },
      );
    case InputType.slider:
      final number = double.tryParse(trimmed);
      return number == null || !number.isFinite ? null : (value: number);
    case InputType.calendar:
      if (trimmed.isEmpty) return (value: null);
      final date = parseDate(trimmed);
      return date == null ? null : (value: date);
  }
}

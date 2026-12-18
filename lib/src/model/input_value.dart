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

import 'package:markdown_widget_builder/src/model/counts_value.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/location_value.dart';
import 'package:markdown_widget_builder/src/model/repeat_value.dart';
import 'package:markdown_widget_builder/src/model/timer_value.dart';

// A text input or variable holds a String, a slider a double, a radio
// group or dropdown a String?, a checkbox group a Set<String>, a calendar a
// DateTime?, a time a String (HH:MM:SS once complete), a table of counts a
// CountsValue, a timer a TimerValue?, a number the String typed, a location
// a LocationValue? and a repeat a RepeatValue? (null until it is shown).

/// [value] as the output writes it, or null when it is no answer. A table
/// of counts and a repeat are returned as they are, for their input's
/// `InputInfo.toResponse` to write out.

Object? responseOf(Object? value) {
  return switch (value) {
    String text => text.trim().isEmpty ? null : text,
    Set<String> set => set.isEmpty ? null : set.toList(),
    DateTime date => formatDate(date),
    CountsValue counts => counts.hasCounts ? counts : null,
    TimerValue timer => timer.toResponse(),
    LocationValue location => location.toResponse(),
    RepeatValue repeat => repeat.filledIn.isEmpty ? null : repeat,
    _ => value,
  };
}

/// [value] as text, as it is put into a `{name}` reference: a number without
/// a trailing `.0`, a date as YYYY-MM-DD, ticked options separated by `, `,
/// a table of counts as its total, a repeat as its number of records filled
/// in, and nothing for no value.

String valueText(Object? value) {
  return switch (value) {
    null => '',
    double number => formatNumber(number),
    Set<String> set => set.join(', '),
    DateTime date => formatDate(date),
    CountsValue counts => '${counts.total}',
    RepeatValue repeat => '${repeat.filledIn.length}',
    _ => value.toString(),
  };
}

/// Whether [a] and [b] are the same value. Sets are compared by content.

bool sameValue(Object? a, Object? b) {
  if (a is Set<String> && b is Set<String>) return setEquals(a, b);
  return a == b;
}

/// The ways of writing an answer of each type that `{name:format}` offers,
/// beyond the answer as [valueText] writes it, for the types whose formats
/// are fixed. Each input works its formats out in `InputInfo.format`; those
/// of other types, such as the fields of a dropdown's options or the
/// questions of a repeat, depend on what the input holds.

const Map<InputType, List<String>> valueFormats = {
  InputType.counts: ['rows', 'total', 'table'],
  InputType.inputSL: textFormats,
  InputType.inputML: textFormats,
  InputType.variable: textFormats,
};

/// The formats of text read as a list separated by commas or line breaks:
/// its distinct items in alphabetical order, separated by commas (`unique`)
/// or one per line (`lines`), and how many there are (`count`).

const List<String> textFormats = ['unique', 'lines', 'count'];

final RegExp _itemBreak = RegExp(r'[,\n]');

/// The distinct items of [text], a list separated by commas or line
/// breaks, in alphabetical order whatever the case.

List<String> distinctItems(String text) {
  final seen = <String>{};
  return [
    for (final part in text.split(_itemBreak))
      if (part.trim() case final item when item.isNotEmpty && seen.add(item))
        item,
  ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}

/// [text] written as one of the [textFormats], or null for another format.

String? formatText(String text, String format) => switch (format) {
  'unique' => distinctItems(text).join(', '),
  'lines' => distinctItems(text).join('  \n'),
  'count' => '${distinctItems(text).length}',
  _ => null,
};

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

// A time of day on the 24-hour clock: H:MM or HH:MM, with or without :SS.

final RegExp _time = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?$');

/// The time of day in [text], written as HH:MM or HH:MM:SS, as seconds
/// since midnight, or null.

int? parseTime(String text) {
  final match = _time.firstMatch(text.trim());
  if (match == null) return null;
  return int.parse(match.group(1)!) * 3600 +
      int.parse(match.group(2)!) * 60 +
      int.parse(match.group(3) ?? '0');
}

/// The time of day in [text] written as HH:MM:SS, or null when [text] is
/// not a time.

String? normaliseTime(String text) {
  final seconds = parseTime(text);
  return seconds == null ? null : formatTime(seconds);
}

/// [seconds] since midnight as HH:MM:SS.

String formatTime(int seconds) =>
    '${_twoDigits(seconds ~/ 3600)}:${_twoDigits(seconds % 3600 ~/ 60)}:'
    '${_twoDigits(seconds % 60)}';

/// The time of [moment] as HH:MM:SS.

String timeOf(DateTime moment) =>
    '${_twoDigits(moment.hour)}:${_twoDigits(moment.minute)}:'
    '${_twoDigits(moment.second)}';

/// The value an input of [type] holds when given [response], an answer as
/// the output writes it (see [responseOf]), wrapped in a record as for
/// [valueFromText]. Returns null when [response] cannot be read.
///
/// A checkbox group takes a list of values; a slider a number; a number
/// input a number or text; a table of counts, a location and a timer a map;
/// a calendar a date written as YYYY-MM-DD; and any other input text. A
/// checkbox value that contains a comma survives a list, but not text,
/// where commas separate the values.

({Object? value})? valueFromResponse(InputType type, Object? response) {
  return switch (response) {
    null =>
      type == InputType.checkbox
          ? (value: <String>{})
          : valueFromText(type, ''),
    List<Object?> list
        when type == InputType.checkbox || type == InputType.variable =>
      (
        value: {
          for (final each in list)
            if (each != null && '$each'.trim().isNotEmpty) '$each'.trim(),
        },
      ),
    num number when type == InputType.slider => (value: number.toDouble()),
    Map<Object?, Object?> map when type == InputType.counts =>
      switch (CountsValue.fromResponse(map)) {
        null => null,
        final counts => (value: counts),
      },
    Map<Object?, Object?> map when type == InputType.location =>
      switch (LocationValue.fromResponse(map)) {
        null => null,
        final location => (value: location),
      },
    num number when type == InputType.number => (
      value: formatNumber(number.toDouble()),
    ),
    Map<Object?, Object?> map when type == InputType.timer =>
      switch (TimerValue.fromResponse(map)) {
        null => null,
        final timer => (value: timer),
      },
    List<Object?> list => valueFromText(type, list.join(', ')),
    _ => valueFromText(type, '$response'),
  };
}

/// What [valueFromText] takes for an input of [type], for messages, with
/// `""` among the choices when [orClear].

String expectedText(InputType type, {bool orClear = false}) {
  final forms = switch (type) {
    InputType.slider => ['a number'],
    InputType.time => ['a time written as HH:MM', '{now}'],
    InputType.calendar => ['a date written as YYYY-MM-DD', '{today}'],
    InputType.location => ['a location written as latitude, longitude'],
    InputType.counts || InputType.timer || InputType.repeat => <String>[],
    _ => ['any text'],
  };
  if (orClear && type != InputType.slider) forms.add('"" to clear it');
  return switch (forms) {
    [final only] => only,
    [final first, final second] => '$first or $second',
    _ => '${forms.sublist(0, forms.length - 1).join(', ')}, or ${forms.last}',
  };
}

/// The value an input of [type] holds when given [text], wrapped in a
/// record so that a null value (no answer) differs from text that cannot
/// be read, for which the result is null.
///
/// Checkbox values are separated by commas. A slider needs a number, a
/// calendar a date written as YYYY-MM-DD, a time HH:MM or HH:MM:SS and a
/// location `latitude, longitude`. A table of counts, a timer and a repeat
/// can only be cleared. Empty text clears any input but a slider.

({Object? value})? valueFromText(InputType type, String text) {
  final trimmed = text.trim();
  switch (type) {
    case InputType.inputSL:
    case InputType.inputML:
    case InputType.variable:
    case InputType.number:
      return (value: text);
    case InputType.location:
      if (trimmed.isEmpty) return (value: null);
      final location = LocationValue.tryParse(trimmed);
      return location == null ? null : (value: location);
    case InputType.repeat:
      // Records can only be cleared from text; they are made afresh when
      // the repeat is next shown.
      return trimmed.isEmpty ? (value: null) : null;
    case InputType.time:
      // A time may be cleared, or given as HH:MM or HH:MM:SS.
      if (trimmed.isEmpty) return (value: '');
      final time = normaliseTime(trimmed);
      return time == null ? null : (value: time);
    case InputType.counts:
      // A table can only be cleared from text.
      return trimmed.isEmpty ? (value: CountsValue.empty) : null;
    case InputType.timer:
      // A timer can only be stopped from text.
      return trimmed.isEmpty ? (value: null) : null;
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

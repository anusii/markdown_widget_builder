/// Text that may refer to the answers, such as `{given} {family}`.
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

import 'dart:math' show Random;

import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/utils/identifier.dart';

// `{name}`, where name is a valid input name, optionally followed by
// `:format`, a way of writing the value that its input offers, which may
// take an argument in brackets, as `{records:list(species)}`, and by
// `|fallback`, the text to give when the value is empty.

final RegExp _reference = RegExp(
  '\\{([$nameChars]+)'
  r'(?::([\p{L}\p{N}_\-]+(?:\([^(){}|]*\))?))?'
  r'(?:\|([^{}]*))?\}',
  unicode: true,
);

/// Names that stand for the moment the value is worked out rather than for
/// an input: `{today}` is the date as YYYY-MM-DD, `{now}` the time as
/// HH:MM:SS and `{random:1-25}` a whole number picked at random from 1 to
/// 25. No input may be named after them.

const Set<String> builtInValues = {'today', 'now', 'random'};

final Random _random = Random();

final RegExp _range = RegExp(r'^(\d+)-(\d+)$');

/// A whole number picked at random from the range in [format], written
/// `low-high`, such as `1-25`; from 1 to 100 when no range is given.

String randomIn(String? format) {
  final match = _range.firstMatch(format ?? '');
  var low = 1;
  var high = 100;
  if (match != null) {
    low = int.parse(match.group(1)!);
    high = int.parse(match.group(2)!);
  }
  if (high < low) (low, high) = (high, low);
  return '${low + _random.nextInt(high - low + 1)}';
}

/// Text in which each `{name}` stands for the current value of that input,
/// or, for a name in [builtInValues], for the date, the time or a random
/// number.
///
/// A reference may also name a format, as `{birds:total}`, which its input
/// works out (see [ConditionScope.format]), and a fallback for an empty
/// value, as `{site|?}`.

class ValueTemplate {
  final String source;

  /// The inputs referred to, in order of first use.

  final Set<String> names;

  /// Whether the text uses a name in [builtInValues], so that it may change
  /// while no answer does.

  final bool usesClock;

  ValueTemplate(this.source)
    : names = {
        for (final m in _reference.allMatches(source))
          if (!builtInValues.contains(m.group(1))) m.group(1)!,
      },
      usesClock = _reference
          .allMatches(source)
          .any((m) => builtInValues.contains(m.group(1)));

  /// Whether the text is always the same: it refers to no input and to no
  /// name in [builtInValues].

  bool get isLiteral => names.isEmpty && !usesClock;

  /// The formats asked of each input, such as `total` for `{birds:total}`.

  Map<String, Set<String>> get formats {
    final formats = <String, Set<String>>{};
    for (final m in _reference.allMatches(source)) {
      final format = m.group(2);
      if (format != null) {
        formats.putIfAbsent(m.group(1)!, () => {}).add(format);
      }
    }
    return formats;
  }

  /// The text with every `{name}` replaced by the value of that input as
  /// [valueText] writes it, or as its format asks, `{today}` and `{now}` by
  /// the date and time at [now], by default the present, and `{random}` by
  /// a random number. An unanswered input gives nothing, or its fallback.

  String render(ConditionScope scope, {DateTime? now}) {
    final moment = now ?? DateTime.now();
    return source.replaceAllMapped(_reference, (m) {
      final name = m.group(1)!;
      final format = m.group(2);
      final text = switch (name) {
        'today' => formatDate(moment),
        'now' => timeOf(moment),
        'random' => randomIn(format),
        _ when format != null =>
          scope.format(name, format) ?? valueText(scope.activeValue(name)),
        _ => valueText(scope.activeValue(name)),
      };
      final fallback = m.group(3);
      return fallback != null && text.trim().isEmpty ? fallback : text;
    });
  }
}

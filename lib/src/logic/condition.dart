/// Conditions on the answers, such as `smoker == yes and age >= 18`.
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

import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/model/counts_value.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';

/// Where a condition reads the answers from.

abstract interface class ConditionScope {
  /// The value of input [name], or null when the input is unknown or sits in
  /// a closed section. Such an input counts as unanswered.

  Object? activeValue(String name);

  /// The value of input [name] written as [format] asks, such as the total
  /// of a table of counts for `total`, or null when its input offers no
  /// such format.

  String? format(String name, String format);
}

/// A comparison between an input and one or more values.

enum Comparator {
  equal('=='),
  notEqual('!='),
  less('<'),
  lessOrEqual('<='),
  greater('>'),
  greaterOrEqual('>='),
  oneOf('in'),
  contains('contains');

  const Comparator(this.symbol);

  /// How the comparison is written in a condition.

  final String symbol;
}

/// A condition on the answers. It is written in the markdown (see
/// `condition_parser.dart`) and checked against the latest answers each time
/// they are needed, so it never holds a stale result.

sealed class Condition {
  const Condition();

  /// Whether the condition holds for the answers in [scope].

  bool holds(ConditionScope scope);

  /// The names of the inputs the condition reads.

  Set<String> get names;
}

/// `name`: the input has an answer, i.e. it would appear in the output.

final class Answered extends Condition {
  final String name;

  /// A way of writing the answer that its input offers, as `{name:format}`
  /// does, tested instead of the answer itself: answered when not empty.

  final String? format;

  const Answered(this.name, [this.format]);

  @override
  bool holds(ConditionScope scope) => format == null
      ? responseOf(scope.activeValue(name)) != null
      : (scope.format(name, format!) ?? '').trim().isNotEmpty;

  @override
  Set<String> get names => {name};
}

/// `name == value`, `name < value`, `name in (a, b)` and so on.
///
/// How a value is compared depends on the input:
///
/// - Text, a radio group or a dropdown: equal when the text matches, or when
///   both are numbers of the same size. Ordering (`<`, `>`) needs numbers,
///   or times of day written as HH:MM or HH:MM:SS.
/// - A time: compared as a time of day.
/// - A table of counts: `contains` holds while the row named has a count
///   above 0.
/// - A slider: compared as a number.
/// - A calendar: compared as a date written as YYYY-MM-DD.
/// - A checkbox group: `==` holds while that option is ticked, `!=` while
///   it is not, and `in` while any of the options listed is ticked.
///
/// An unanswered input equals nothing, so only `!=` holds for it.

final class Comparison extends Condition {
  final String name;
  final Comparator op;

  /// The values to compare with: one, or several for [Comparator.oneOf].
  /// A value may refer to inputs as `{name}`, as a [ValueTemplate] does,
  /// and is then compared with what they hold at the time.

  final List<String> values;

  /// A way of writing the answer that its input offers, as `{name:format}`
  /// does, such as `count` for the records of a repeat. The text it gives
  /// is compared instead of the answer.

  final String? format;

  const Comparison(this.name, this.op, this.values, {this.format});

  @override
  Set<String> get names => {
    name,
    for (final value in values)
      if (value.contains('{')) ...ValueTemplate(value).names,
  };

  @override
  bool holds(ConditionScope scope) {
    final actual = format == null
        ? scope.activeValue(name)
        : scope.format(name, format!);
    final values = [
      for (final value in this.values)
        value.contains('{') ? ValueTemplate(value).render(scope) : value,
    ];
    switch (op) {
      case Comparator.equal:
        return _equals(actual, values.single);
      case Comparator.notEqual:
        return !_equals(actual, values.single);
      case Comparator.oneOf:
        return values.any((value) => _equals(actual, value));
      case Comparator.contains:
        return _contains(actual, values.single);
      case Comparator.less:
      case Comparator.lessOrEqual:
      case Comparator.greater:
      case Comparator.greaterOrEqual:
        final order = _order(actual, values.single);
        if (order == null) return false;
        return switch (op) {
          Comparator.less => order < 0,
          Comparator.lessOrEqual => order <= 0,
          Comparator.greater => order > 0,
          _ => order >= 0,
        };
    }
  }

  static bool _equals(Object? actual, String expected) {
    return switch (actual) {
      null => false,
      Set<String> ticked => ticked.contains(expected),
      String text => text.trim() == expected || _order(text, expected) == 0,
      _ => _order(actual, expected) == 0,
    };
  }

  /// Whether [actual] holds [expected]: as one of its ticked options, as a
  /// row with counts, or as part of its text, whatever the case.

  static bool _contains(Object? actual, String expected) {
    return switch (actual) {
      null => false,
      Set<String> ticked => ticked.contains(expected),
      CountsValue counts => counts.rowHasCounts(expected),
      _ => valueText(actual).toLowerCase().contains(expected.toLowerCase()),
    };
  }

  /// How [actual] compares with [expected], or null when they cannot be
  /// ordered, e.g. a word and a number.

  static int? _order(Object? actual, String expected) {
    switch (actual) {
      case double number:
        final other = double.tryParse(expected);
        return other == null ? null : number.compareTo(other);
      case DateTime date:
        final other = parseDate(expected);
        return other == null ? null : date.compareTo(other);
      case String text:
        // Times of day, such as 07:30 or 12:00:00, are compared as times.
        final time = parseTime(text);
        final otherTime = parseTime(expected);
        if (time != null && otherTime != null) {
          return time.compareTo(otherTime);
        }
        final number = double.tryParse(text.trim());
        final other = double.tryParse(expected);
        return number == null || other == null ? null : number.compareTo(other);
      default:
        return null;
    }
  }
}

/// `not condition`.

final class Not extends Condition {
  final Condition condition;

  const Not(this.condition);

  @override
  bool holds(ConditionScope scope) => !condition.holds(scope);

  @override
  Set<String> get names => condition.names;
}

/// `a and b and ...`: every part holds.

final class AllOf extends Condition {
  final List<Condition> parts;

  const AllOf(this.parts);

  @override
  bool holds(ConditionScope scope) => parts.every((c) => c.holds(scope));

  @override
  Set<String> get names => {for (final c in parts) ...c.names};
}

/// `a or b or ...`: at least one part holds.

final class AnyOf extends Condition {
  final List<Condition> parts;

  const AnyOf(this.parts);

  @override
  bool holds(ConditionScope scope) => parts.any((c) => c.holds(scope));

  @override
  Set<String> get names => {for (final c in parts) ...c.names};
}

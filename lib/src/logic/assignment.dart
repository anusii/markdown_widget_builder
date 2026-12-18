/// Answers given when a button is pressed or a timer started.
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

import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/logic/condition_parser.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/parser/list_parsing.dart';
import 'package:markdown_widget_builder/src/utils/identifier.dart';

/// `- name = value` in the list of a button or timer: when it is pressed,
/// input [name] is given [value], in which `{other}` stands for the answer
/// to `other`, `{today}` for the date and `{now}` for the time. Written
/// `- name = value when condition`, it is given only if [when] then holds.

class Assignment {
  final String name;
  final ValueTemplate value;

  /// When to give the value; null for always.

  final Condition? when;

  const Assignment(this.name, this.value, {this.when});

  /// The names of the inputs the value and condition read.

  Set<String> get names => {...value.names, ...?when?.names};
}

// `name = value`, where name is a valid input name.

final RegExp _assignment = RegExp(
  '^([$nameChars]+)\\s*=\\s*(.*)\$',
  unicode: true,
);

// The word that starts the condition of an assignment.

final RegExp _when = RegExp(r'\swhen\s');

/// One line of the list of a button or timer, as written: the [name] of an
/// input that must be answered first or, with a [value], the answer to give
/// it, perhaps only [when] a condition holds.

typedef ActionLine = ({String name, String? value, String? when});

/// Reads one line of the list of a button or timer. A value in quotes loses
/// them, so `""` is empty; a value that contains the word "when" must be
/// quoted.

ActionLine readActionLine(String line) {
  final match = _assignment.firstMatch(line.trim());
  if (match == null) return (name: line.trim(), value: null, when: null);
  final (value, condition) = _splitWhen(match.group(2)!.trim());
  return (name: match.group(1)!, value: value, when: condition);
}

/// The list of a button or timer: the names of inputs that must be answered
/// first, one per line, and the answers to give, one `name = value` per
/// line, each perhaps followed by `when condition` (see [readActionLine]).
///
/// Throws a [ConditionFormatException] for a condition that cannot be read.

({List<String> required, List<Assignment> assignments}) parseActionList(
  String body,
) {
  final required = <String>[];
  final assignments = <Assignment>[];
  for (final item in parseList(body)) {
    final line = readActionLine(item);
    final value = line.value;
    if (value == null) {
      required.add(line.name);
      continue;
    }
    final condition = line.when;
    assignments.add(
      Assignment(
        line.name,
        ValueTemplate(value),
        when: condition == null ? null : parseCondition(condition),
      ),
    );
  }
  return (required: required, assignments: assignments);
}

/// [text] split into its value, without quotes, and its condition, if any.
/// A quote left open, or followed by anything but `when`, is kept.

(String, String?) _splitWhen(String text) {
  final quote = text.isEmpty ? '' : text[0];
  if (quote == '"' || quote == "'") {
    final close = text.indexOf(quote, 1);
    if (close > 0) {
      final rest = text.substring(close + 1).trim();
      if (rest.isEmpty) return (text.substring(1, close), null);
      if (rest.startsWith('when ')) {
        return (text.substring(1, close), rest.substring(5).trim());
      }
    }
    return (text, null);
  }
  final at = _when.firstMatch(text);
  if (at == null) return (text, null);
  return (text.substring(0, at.start).trim(), text.substring(at.end).trim());
}

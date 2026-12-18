/// Writes conditions as `parseCondition` reads them.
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
import 'package:markdown_widget_builder/src/utils/identifier.dart';

final RegExp _reference = RegExp(r'^\{[^{}]+\}$');

/// [condition] written so that [parseCondition] reads it back the same.

String writeCondition(Condition condition) => switch (condition) {
  Answered(:final name, :final format) => _subject(name, format),
  Comparison(:final name, :final format, :final op, :final values) =>
    switch (op) {
      Comparator.oneOf =>
        '${_subject(name, format)} in '
            '(${values.map(writeConditionValue).join(', ')})',
      _ =>
        '${_subject(name, format)} ${op.symbol} '
            '${writeConditionValue(values.single)}',
    },
  Not(:final condition) => 'not ${_grouped(condition)}',
  AllOf(:final parts) =>
    parts
        .map(
          (part) => part is AnyOf
              ? '(${writeCondition(part)})'
              : writeCondition(part),
        )
        .join(' and '),
  AnyOf(:final parts) => parts.map(writeCondition).join(' or '),
};

/// [value] as a condition compares with it: as it is when it is one word or
/// a reference such as `{site}`, otherwise in quotes. A condition has no
/// escapes, so a value holding both kinds of quote cannot be written.

String writeConditionValue(String value) {
  final isWord = isIdentifier(value) && !conditionKeywords.contains(value);
  if (isWord || _reference.hasMatch(value)) return value;
  return value.contains('"') ? "'$value'" : '"$value"';
}

String _subject(String name, String? format) =>
    format == null ? name : '$name:$format';

/// [condition] in brackets when it joins tests, as after `not`.

String _grouped(Condition condition) => condition is AllOf || condition is AnyOf
    ? '(${writeCondition(condition)})'
    : writeCondition(condition);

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

import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';

// `{name}`, where name is a valid input name.

final RegExp _reference = RegExp(r'\{([\p{L}\p{N}_.\-]+)\}', unicode: true);

/// Text in which each `{name}` stands for the current value of that input.

class ValueTemplate {
  final String source;

  /// The names referred to, in order of first use.

  final Set<String> names;

  ValueTemplate(this.source)
    : names = {for (final m in _reference.allMatches(source)) m.group(1)!};

  /// Whether the text refers to no input, so it is always the same.

  bool get isLiteral => names.isEmpty;

  /// The text with every `{name}` replaced by the value of that input as
  /// [valueText] writes it. An unanswered input gives nothing.

  String render(ConditionScope scope) => source.replaceAllMapped(
    _reference,
    (m) => valueText(scope.activeValue(m.group(1)!)),
  );
}

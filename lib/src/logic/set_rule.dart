/// A rule that fills in an input when other answers change.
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
import 'package:markdown_widget_builder/src/logic/value_template.dart';

/// `%% Set(name, value, [when])`: sets input [target] to [value] when one of
/// the inputs it reads changes and [when] then holds.
///
/// The rule reacts to a change rather than holding the target fixed, so the
/// user may still edit the target afterwards.

class SetRule {
  /// The input to set.

  final String target;

  /// The value to give it; `{name}` stands for the value of another input.

  final ValueTemplate value;

  /// The condition under which the rule applies, or null for always.

  final Condition? when;

  /// Ids of the sections enclosing the rule. It applies only while they are
  /// all open.

  final List<String> sectionPath;

  /// The inputs whose changes set the rule off: those named in [when] and
  /// in [value].

  final Set<String> triggers;

  SetRule({
    required this.target,
    required this.value,
    required this.sectionPath,
    this.when,
  }) : triggers = {...?when?.names, ...value.names};
}

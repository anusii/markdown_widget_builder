/// What the parser learns about each input.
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
import 'package:markdown_widget_builder/src/model/counts_value.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';

/// One option of a radio group, checkbox group or dropdown, offered while
/// [when] holds, or always when it is null.

class Choice {
  final String value;
  final Condition? when;

  /// The text shown for the option, when it is not [value] itself.

  final String? label;

  /// Values that go with the option, such as a code for a database, which
  /// `{name:key}` gives for the option chosen.

  final Map<String, String> fields;

  const Choice(this.value, [this.when, this.label, this.fields = const {}]);

  /// The text shown for the option.

  String get shown => label ?? value;
}

/// An input found by the latest parse.

class InputInfo {
  final InputType type;

  /// Ids of the sections enclosing the input, outermost first.

  final List<String> sectionPath;

  /// The text shown with the input, if any.

  final String? label;

  final List<Choice> _choices = [];

  /// The range of a slider.

  double? min;
  double? max;

  /// Inputs whose change empties this input, as a change of study empties
  /// a table of counts whose rows belong to the study. It is emptied to
  /// [resetTo].

  Set<String> resetOn = const {};
  Object? resetTo;

  /// The answer to write to the output for [value], when it is more than
  /// the value itself, e.g. a table of counts with its columns. Null leaves
  /// the input out.

  Object? Function(Object? value, ConditionScope scope)? toResponse;

  /// What is wrong with [value], if anything, beyond its being unanswered:
  /// e.g. a row added to a table of counts with no count. Buttons that save
  /// or hand over the answers refuse while any input has a problem.

  String? Function(Object? value)? problem;

  /// [value] written as [format] asks, as `{name:format}` in a value or a
  /// review does, e.g. the total of a table of counts for `total`; null
  /// when the input offers no such format.

  String? Function(Object? value, String format, ConditionScope scope)? format;

  /// For a value worked out afresh from other answers whenever it is read,
  /// as `%% Variable(name, calculate=...)` is: how to work it out.

  Object? Function(ConditionScope scope)? compute;

  /// The inputs [compute] reads.

  Set<String> dependsOn = const {};

  InputInfo(this.type, this.sectionPath, {this.label});

  /// Adds an option. Radio and checkbox options are added one at a time, as
  /// their commands are rendered.

  void addChoice(Choice choice) => _choices.add(choice);

  /// The options offered for the answers in [scope], in order, each once.

  List<String> choicesIn(ConditionScope scope) => [
    ...{
      for (final choice in _choices)
        if (choice.when?.holds(scope) ?? true) choice.value,
    },
  ];

  /// The text shown for the option [value]: its label, if it has one.

  String labelOf(String value) {
    for (final choice in _choices) {
      if (choice.value == value) return choice.shown;
    }
    return value;
  }

  /// The labels of the options, by value, for the options that have one.

  Map<String, String> get labels => {
    for (final choice in _choices)
      if (choice.label != null) choice.value: choice.label!,
  };

  /// The field [key] of the option [value]: empty when the option has no
  /// such field but another option has, and null when no option has it.

  String? fieldOf(String? value, String key) {
    if (!_choices.any((choice) => choice.fields.containsKey(key))) return null;
    for (final choice in _choices) {
      if (choice.value == value) return choice.fields[key] ?? '';
    }
    return '';
  }

  /// Whether the options offered change with the answer to input [name].

  bool choicesDependOn(String name) =>
      resetOn.contains(name) ||
      _choices.any((c) => c.when?.names.contains(name) ?? false);

  /// The value this input takes from [text], or null when [text] is not a
  /// valid value for it: a number for a slider (kept within its range), a
  /// date for a calendar, or options it offers for a radio group, checkbox
  /// group or dropdown.

  ({Object? value})? valueFrom(String text, ConditionScope scope) {
    final read = valueFromText(type, text);
    if (read == null) return null;

    return switch (read.value) {
      double number => (value: number.clamp(min ?? number, max ?? number)),
      String choice when _hasChoices =>
        choicesIn(scope).contains(choice) ? read : null,
      Set<String> ticked =>
        choicesIn(scope).toSet().containsAll(ticked) ? read : null,
      _ => read,
    };
  }

  /// [current] without the options no longer offered for the answers in
  /// [scope], or null when nothing needs to change. An input with [resetOn]
  /// is instead emptied to [resetTo], unless it is empty already.

  ({Object? value})? prune(Object? current, ConditionScope scope) {
    if (resetOn.isNotEmpty) {
      final empty = current is CountsValue
          ? current.isEmpty
          : responseOf(current) == null;
      return empty ? null : (value: resetTo);
    }
    if (!_choices.any((c) => c.when != null)) return null;
    final offered = choicesIn(scope);
    return switch (current) {
      String choice when !offered.contains(choice) => (value: null),
      Set<String> ticked when !offered.toSet().containsAll(ticked) => (
        value: ticked.intersection(offered.toSet()),
      ),
      _ => null,
    };
  }

  bool get _hasChoices => type == InputType.radio || type == InputType.dropdown;
}

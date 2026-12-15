/// The inputs of a survey, read from its markdown without showing it.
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

import 'package:markdown_widget_builder/src/commands/command.dart';
import 'package:markdown_widget_builder/src/commands/registry.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/parser/argument_binder.dart';
import 'package:markdown_widget_builder/src/parser/command_scanner.dart';

/// One input of a survey, as [surveyFields] finds it.

class SurveyField {
  /// The name of the input: its key in the output.

  final String name;

  /// The command that makes it, such as `Dropdown` or `Repeat`.

  final String command;

  /// The text shown with it, if any, as written.

  final String? label;

  /// For a `%% Repeat`, the inputs of each record, in order.

  final List<SurveyField> fields;

  const SurveyField(
    this.name,
    this.command, {
    this.label,
    this.fields = const [],
  });

  @override
  String toString() => fields.isEmpty ? name : '$name(${fields.join(', ')})';
}

/// The inputs whose answers [content] outputs, in document order, each
/// once: e.g. to lay out a table of many surveys' answers. Variables with
/// `output=no` are left out. Commands that cannot be read are skipped, as
/// they show an error box instead of an input.

List<SurveyField> surveyFields(String content) {
  final tokens = tokenize(content);
  final fields = <SurveyField>[];
  final seen = <String>{};

  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    if (token.error != null) continue;
    try {
      final found = findCommand(token.name);
      if (found.part == CommandPart.end) continue;
      final definition = found.definition;
      var body = '';
      int? end;
      if (found.part == CommandPart.begin) {
        end = _matchingEnd(tokens, i, definition.name);
        if (end == null) continue;
        body = content.substring(token.end, tokens[end].start);
      }
      final args = bindArguments(definition, token.args);
      final name = args['name']?.trim();
      final input = definition.input;
      if (input != null &&
          name != null &&
          isIdentifier(name) &&
          !(input == InputType.variable && args['output']?.trim() == 'no') &&
          seen.add(name)) {
        fields.add(
          SurveyField(
            name,
            input.command,
            label: args['label'],
            fields: input == InputType.repeat ? surveyFields(body) : const [],
          ),
        );
      }
      if (end != null && (!definition.parsesBody || input != null)) i = end;
    } on CommandError {
      continue;
    }
  }
  return fields;
}

/// The index of the `-End` token that closes the block opened at [begin].

int? _matchingEnd(List<CommandToken> tokens, int begin, String name) {
  var depth = 0;
  for (var i = begin; i < tokens.length; i++) {
    final token = tokens[i];
    if (token.error != null) continue;
    try {
      final found = findCommand(token.name);
      if (found.part == CommandPart.oneLine) continue;
      if (found.definition.name != name) continue;
      depth += found.part == CommandPart.begin ? 1 : -1;
      if (depth == 0) return i;
    } on CommandError {
      continue;
    }
  }
  return null;
}

/// Binds the arguments of a command to its parameters.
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
import 'package:markdown_widget_builder/src/parser/command_scanner.dart';
import 'package:markdown_widget_builder/src/utils/identifier.dart';

/// Matches [args] to the parameters of [definition].
///
/// Positional values come first, in the order of the parameters; named
/// values (`key=value`) may follow in any order. An empty unquoted value
/// counts as omitted, and an omitted parameter takes its fallback, if any.
/// A non-empty value of a parameter marked [ParamSpec.quoted] must be given
/// in quotes.
///
/// Throws a [CommandError] describing the first problem found.

Map<String, String> bindArguments(
  CommandDefinition definition,
  List<Argument> args,
) {
  final params = definition.params;
  final values = <String, String>{};
  final given = <String>{};
  bool seenNamed = false;
  int position = 0;

  for (final arg in args) {
    final ParamSpec param;
    final key = arg.key;

    if (key == null) {
      if (seenNamed) {
        throw CommandError(
          'Positional value "${arg.value}" after a named parameter. '
          'Put positional values first.',
        );
      }
      if (position >= params.length) {
        throw CommandError(
          params.isEmpty
              ? 'This command takes no parameters.'
              : 'Too many values. Usage: ${definition.usage}',
        );
      }
      param = params[position++];
    } else {
      seenNamed = true;
      param = params.firstWhere(
        (p) => p.name == key,
        orElse: () => throw CommandError(_unknownParam(definition, arg)),
      );
    }

    if (!given.add(param.name)) {
      throw CommandError('Parameter "${param.name}" is given twice.');
    }
    if (param.quoted && !arg.quoted && arg.value.isNotEmpty) {
      throw CommandError(_unquoted(definition, param, arg));
    }
    if (arg.value.isNotEmpty || arg.quoted) values[param.name] = arg.value;
  }

  for (final param in params) {
    if (values.containsKey(param.name)) continue;
    if (param.required) {
      throw CommandError(
        'Missing parameter "${param.name}". Usage: ${definition.usage}',
      );
    }
    final fallback = param.fallback;
    if (fallback != null) values[param.name] = fallback;
  }

  return values;
}

/// Explains that [arg] must be quoted, showing it written in quotes.

String _unquoted(CommandDefinition definition, ParamSpec param, Argument arg) {
  final key = arg.key == null ? '' : '${arg.key}=';
  final value = arg.value.replaceAll('"', r'\"');
  return 'Put "${param.name}" in quotes: $key"$value". '
      'Usage: ${definition.usage}';
}

/// Explains that the key of [arg] is not a parameter of [definition],
/// suggesting what was probably meant.

String _unknownParam(CommandDefinition definition, Argument arg) {
  final key = arg.key!;
  final match = sameButCase(key, definition.params.map((p) => p.name));
  final String hint;
  if (match != null) {
    hint = 'Did you mean "$match"? ';
  } else if (definition.params.any((p) => p.name == 'when')) {
    // Most likely a condition written with `=`, such as `smoker = yes`.

    hint = 'To compare in a condition, write "==": $key == ${arg.value}. ';
  } else {
    hint = '';
  }
  return 'Unknown parameter "$key". $hint'
      'Usage: ${definition.usage}';
}

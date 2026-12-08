/// The registry of every command the parser understands.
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

import 'package:markdown_widget_builder/src/commands/block_commands.dart';
import 'package:markdown_widget_builder/src/commands/button_commands.dart';
import 'package:markdown_widget_builder/src/commands/command.dart';
import 'package:markdown_widget_builder/src/commands/content_commands.dart';
import 'package:markdown_widget_builder/src/commands/input_commands.dart';
import 'package:markdown_widget_builder/src/commands/option_commands.dart';

/// Every command the parser understands. Add new definitions here.

final List<CommandDefinition> _allCommands = [
  ...inputCommands,
  ...optionCommands,
  ...contentCommands,
  ...buttonCommands,
  ...blockCommands,
];

final Map<String, CommandDefinition> _oneLine = {
  for (final c in _allCommands)
    if (!c.isBlock) c.name: c,
};

final Map<String, CommandDefinition> _blocks = {
  for (final c in _allCommands)
    if (c.isBlock) c.name: c,
};

/// Which part of a command a token is.

enum CommandPart { oneLine, begin, end }

/// The definition named by a token's name, e.g. `Slider` or `Hidden-Begin`,
/// and which part of the command the token is.
///
/// Throws a [CommandError] for an unknown name. Names are case-sensitive.

({CommandDefinition definition, CommandPart part}) findCommand(String name) {
  final CommandPart part;
  final String base;

  if (name.endsWith('-Begin')) {
    part = CommandPart.begin;
    base = name.substring(0, name.length - '-Begin'.length);
  } else if (name.endsWith('-End')) {
    part = CommandPart.end;
    base = name.substring(0, name.length - '-End'.length);
  } else {
    part = CommandPart.oneLine;
    base = name;
  }

  final definition = part == CommandPart.oneLine
      ? _oneLine[base]
      : _blocks[base];
  if (definition == null) throw CommandError(_unknown(name));
  return (definition: definition, part: part);
}

String _unknown(String name) {
  final lower = name.toLowerCase();
  final candidates = [
    ..._oneLine.keys,
    for (final block in _blocks.keys) ...['$block-Begin', '$block-End'],
  ];
  for (final candidate in candidates) {
    if (candidate.toLowerCase() == lower) {
      return 'Unknown command "$name". Did you mean "$candidate"? '
          'Command names are case-sensitive.';
    }
  }
  return 'Unknown command "$name".';
}

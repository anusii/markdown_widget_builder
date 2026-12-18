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
import 'package:markdown_widget_builder/src/commands/logic_commands.dart';
import 'package:markdown_widget_builder/src/commands/option_commands.dart';
import 'package:markdown_widget_builder/src/commands/record_commands.dart';
import 'package:markdown_widget_builder/src/commands/table_commands.dart';
import 'package:markdown_widget_builder/src/commands/text_commands.dart';
import 'package:markdown_widget_builder/src/utils/identifier.dart';

/// Every command the parser understands, gathered from the lists of each
/// kind of command. A new list of definitions is added here.

final List<CommandDefinition> _allCommands = [
  ...inputCommands,
  ...optionCommands,
  ...contentCommands,
  ...textCommands,
  ...buttonCommands,
  ...blockCommands,
  ...logicCommands,
  ...tableCommands,
  ...recordCommands,
];

/// Every command the parser understands, for tools that list them.

final List<CommandDefinition> commandDefinitions = List.unmodifiable(
  _allCommands,
);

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

/// The definition named by [name], such as `Slider` or `Hidden-Begin`, and
/// which part of the command [name] is.
///
/// Throws a [CommandError] for an unknown name. Names are case-sensitive.

({CommandDefinition definition, CommandPart part}) findCommand(String name) =>
    tryFindCommand(name) ?? (throw CommandError(_unknown(name)));

/// The definition named by [name] and which part of the command [name] is,
/// as [findCommand] gives them, or null for an unknown name.

({CommandDefinition definition, CommandPart part})? tryFindCommand(
  String name,
) {
  final (:base, :part) = _split(name);
  final definition = part == CommandPart.oneLine
      ? _oneLine[base]
      : _blocks[base];
  return definition == null ? null : (definition: definition, part: part);
}

/// [name] without `-Begin` or `-End`, and which part it names.

({String base, CommandPart part}) _split(String name) {
  for (final (suffix, part) in const [
    ('-Begin', CommandPart.begin),
    ('-End', CommandPart.end),
  ]) {
    if (name.endsWith(suffix)) {
      return (base: name.substring(0, name.length - suffix.length), part: part);
    }
  }
  return (base: name, part: CommandPart.oneLine);
}

// Heading and alignment names from before 0.0.14, such as `H2Center` or
// `AlignRight`, where the alignment was part of the name.

final RegExp _retiredAlignment = RegExp(
  r'^(H[1-6]|Align)(Left|Right|Center|Justify)$',
);

/// Explains why [name] is not a command, suggesting what was probably meant.

String _unknown(String name) {
  final (:base, :part) = _split(name);
  final match = sameButCase(name, [
    ..._oneLine.keys,
    for (final block in _blocks.keys) ...['$block-Begin', '$block-End'],
  ]);
  if (match != null) {
    return 'Unknown command "$name". Did you mean "$match"? '
        'Command names are case-sensitive.';
  }

  final retired = _retiredAlignment.firstMatch(base);
  if (retired != null) {
    final command = retired.group(1)!;
    final align = retired.group(2)!.toLowerCase();
    return '"%% $name" is no longer supported. Write the alignment as a '
        'parameter: %% $command(text, $align).';
  }

  // A one-line command written as a block, or a block without -Begin.

  final oneLine = _oneLine[base];
  if (part != CommandPart.oneLine && oneLine != null) {
    return '"%% $base" is a one-line command, without -Begin or -End. '
        'Usage: ${oneLine.usage}';
  }
  final block = _blocks[base];
  if (part == CommandPart.oneLine && block != null) {
    return '"%% $base" is a block. Usage: ${block.usage} ... %% $base-End';
  }

  return 'Unknown command "$name".';
}

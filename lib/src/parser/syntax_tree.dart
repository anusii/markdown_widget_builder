/// Reads a form's markdown into text and commands, without showing it.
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
import 'package:markdown_widget_builder/src/parser/argument_binder.dart';
import 'package:markdown_widget_builder/src/parser/command_scanner.dart';

/// A piece of a form's markdown, spanning [start] to [end] of its source.

sealed class SyntaxNode {
  final int start;
  final int end;

  const SyntaxNode(this.start, this.end);
}

/// Markdown between commands, as written, so `\%%` keeps its backslash.

final class TextNode extends SyntaxNode {
  final String text;

  const TextNode(super.start, super.end, this.text);
}

/// A command and, for a block, everything up to its `-End`.

final class CommandNode extends SyntaxNode {
  final CommandDefinition definition;

  /// The value of each parameter; an omitted parameter takes its fallback,
  /// if it has one.

  final Map<String, String> arguments;

  /// The text between `-Begin` and `-End`, or null for a one-line command.

  final String? body;

  /// The source of the node, from `%%` to the end of the command, or of its
  /// `-End` for a block.

  final String raw;

  /// The command itself, without the body of a block.

  final String head;

  const CommandNode(
    super.start,
    super.end, {
    required this.definition,
    required this.arguments,
    required this.body,
    required this.raw,
    required this.head,
  });

  bool get isBlock => body != null;
}

/// A command that cannot be read, kept as written, with the reason.

final class InvalidCommandNode extends SyntaxNode {
  /// The source of the node, from `%%` to the end of the command, or of its
  /// `-End` for a block.

  final String raw;

  /// The command itself, without the body of a block.

  final String head;

  final String message;

  const InvalidCommandNode(
    super.start,
    super.end, {
    required this.raw,
    required this.head,
    required this.message,
  });
}

/// The text and commands of [source], in order, read as the form is shown.
/// The body of a block is not read: pass it to [parseDocument] again when
/// its definition [CommandDefinition.parsesBody].
///
/// A form is read again each time it is rebuilt, so the nodes of the most
/// recently read sources are cached. The lists returned are unmodifiable,
/// so sharing them is safe.

List<SyntaxNode> parseDocument(String source) {
  final kept = _recent.remove(source);
  if (kept != null) return _recent[source] = kept;
  final nodes = List<SyntaxNode>.unmodifiable(_parse(source));
  _recent[source] = nodes;
  if (_recent.length > _keep) _recent.remove(_recent.keys.first);
  return nodes;
}

// The nodes of the sources read most recently, the latest last, at most
// `_keep` of them.

final Map<String, List<SyntaxNode>> _recent = {};
const int _keep = 64;

List<SyntaxNode> _parse(String source) {
  final tokens = tokenize(source);
  final nodes = <SyntaxNode>[];
  var textStart = 0;

  void addText(int end) {
    if (end > textStart) {
      nodes.add(TextNode(textStart, end, source.substring(textStart, end)));
    }
  }

  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    addText(token.start);
    var end = token.end;
    try {
      if (token.error case final String error) throw CommandError(error);
      final (:definition, :part) = findCommand(token.name);
      String? body;
      switch (part) {
        case CommandPart.end:
          throw CommandError(
            '"%% ${token.name}" has no matching '
            '"%% ${definition.name}-Begin".',
          );
        case CommandPart.begin:
          final close = _matchingEnd(tokens, i, definition.name);
          if (close == null) {
            throw CommandError(
              '"%% ${token.name}" has no matching '
              '"%% ${definition.name}-End".',
            );
          }
          body = source.substring(token.end, tokens[close].start);
          end = tokens[close].end;
          i = close;
        case CommandPart.oneLine:
          break;
      }
      nodes.add(
        CommandNode(
          token.start,
          end,
          definition: definition,
          arguments: Map.unmodifiable(bindArguments(definition, token.args)),
          body: body,
          raw: source.substring(token.start, end),
          head: token.raw,
        ),
      );
    } on CommandError catch (e) {
      nodes.add(
        InvalidCommandNode(
          token.start,
          end,
          raw: source.substring(token.start, end),
          head: token.raw,
          message: e.message,
        ),
      );
    }
    textStart = end;
  }
  addText(source.length);
  return nodes;
}

/// The index of the `-End` that closes the block [name] opened at [begin].
/// Blocks of the same name may nest.

int? _matchingEnd(List<CommandToken> tokens, int begin, String name) {
  var depth = 0;
  for (var i = begin; i < tokens.length; i++) {
    final edge = _blockEdge(tokens[i]);
    if (edge == null || edge.name != name) continue;
    depth += edge.isBegin ? 1 : -1;
    if (depth == 0) return i;
  }
  return null;
}

/// The block name of a `-Begin` or `-End` token and whether it begins the
/// block, or null for any other token.

({String name, bool isBegin})? _blockEdge(CommandToken token) {
  if (token.error != null) return null;
  final found = tryFindCommand(token.name);
  if (found == null || found.part == CommandPart.oneLine) return null;
  return (
    name: found.definition.name,
    isBegin: found.part == CommandPart.begin,
  );
}

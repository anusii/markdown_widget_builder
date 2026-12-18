/// Turns markdown with `%%` commands into pages of widgets.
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

import 'package:flutter/widgets.dart';

import 'package:markdown_widget_builder/src/commands/command.dart';
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/page_accumulator.dart';
import 'package:markdown_widget_builder/src/parser/syntax_tree.dart';
import 'package:markdown_widget_builder/src/widgets/command_error_box.dart';
import 'package:markdown_widget_builder/src/widgets/markdown_text.dart';

/// Turns markdown with `%%` commands into pages of widgets.
///
/// Text between commands is rendered as markdown. Each command is looked up
/// in the registry, its arguments are bound to its parameters, and its
/// definition renders it. A command that cannot be rendered is shown as its
/// source with the reason.

class CommandParser {
  final BuildContext context;
  final String content;
  final SurveyState state;
  final SurveyConfig config;
  final VoidCallback rebuild;

  /// Ids of the sections enclosing [content], outermost first. Empty for
  /// the top-level document.

  final List<String> sectionPath;

  /// Whether [content] is the whole document rather than the body of a
  /// block such as a section or a row.

  final bool isTopLevel;

  /// Whether [content] sits directly in a row.

  final bool inRow;

  const CommandParser({
    required this.context,
    required this.content,
    required this.state,
    required this.config,
    required this.rebuild,
    this.sectionPath = const [],
    this.isTopLevel = true,
    this.inRow = false,
  });

  /// Parses [content] and returns its pages.

  List<List<Widget>> parse() {
    final nodes = parseDocument(content);
    if (isTopLevel) {
      state.beginParse();
      _prepare(nodes);
    }

    final page = PageAccumulator();
    final ctx = CommandContext(
      context: context,
      state: state,
      config: config,
      rebuild: rebuild,
      sectionPath: sectionPath,
      page: page,
      parseNested: _parseNested,
      parseRecord: _parseRecord,
      isTopLevel: isTopLevel,
      inRow: inRow,
    );

    for (final node in nodes) {
      if (ctx.stopped) break;
      switch (node) {
        case TextNode(:final text):
          if (text.trim().isNotEmpty) page.add(MarkdownText(data: text));
        case InvalidCommandNode(:final head, :final message):
          page.add(CommandErrorBox(source: head, message: message));
        case CommandNode(:final definition, :final arguments, :final body):
          try {
            definition.render(ctx, Invocation(arguments, body: body ?? ''));
          } on CommandError catch (e) {
            page.add(CommandErrorBox(source: node.head, message: e.message));
          }
      }
    }
    return page.finish();
  }

  /// Goes over the whole document before anything is rendered: declares
  /// every input, so that commands may refer to inputs further down, and
  /// runs each command's [CommandDefinition.prepare]. The body of a block is
  /// gone over only when its definition [CommandDefinition.parsesBody].
  /// Problems are left to be reported when rendering.

  void _prepare(List<SyntaxNode> nodes) {
    for (final node in nodes) {
      if (node is! CommandNode) continue;
      final definition = node.definition;
      try {
        final call = Invocation(node.arguments, body: node.body ?? '');
        final input = definition.input;
        final name = call['name']?.trim();
        if (input != null && name != null && isIdentifier(name)) {
          state.declare(name, input);
        }
        definition.prepare?.call(state, call);
      } on CommandError {
        // Reported when rendering.
      }
      if (node.body case final String body when definition.parsesBody) {
        _prepare(parseDocument(body));
      }
    }
  }

  /// Parses the body of a block with a nested parser. A [sectionId] is
  /// added to the [sectionPath] of the inputs in the body.

  List<List<Widget>> _parseNested(
    String body, {
    String? sectionId,
    bool inRow = false,
  }) {
    return CommandParser(
      context: context,
      content: body,
      state: state,
      config: config,
      rebuild: rebuild,
      sectionPath: sectionId == null
          ? sectionPath
          : [...sectionPath, sectionId],
      isTopLevel: false,
      inRow: inRow,
    ).parse();
  }

  /// Parses the body of a repeat as a survey of its own, answered in the
  /// [record]'s state.

  List<List<Widget>> _parseRecord(String body, SurveyState record) =>
      CommandParser(
        context: context,
        content: body,
        state: record,
        config: config,
        rebuild: rebuild,
      ).parse();
}

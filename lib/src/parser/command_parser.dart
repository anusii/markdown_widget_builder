/// Turns markdown with %% commands into pages of widgets.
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
import 'package:markdown_widget_builder/src/commands/registry.dart';
import 'package:markdown_widget_builder/src/model/survey_config.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/argument_binder.dart';
import 'package:markdown_widget_builder/src/parser/command_scanner.dart';
import 'package:markdown_widget_builder/src/parser/page_accumulator.dart';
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
    final tokens = tokenize(content);
    if (isTopLevel) {
      state.beginParse();
      _prepare(tokens);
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

    int index = 0;
    int textStart = 0;

    while (index < tokens.length && !ctx.stopped) {
      _addText(page, textStart, tokens[index].start);
      final next = _render(ctx, tokens, index);
      index = next.index;
      textStart = next.textStart;
    }

    if (!ctx.stopped) _addText(page, textStart, content.length);
    return page.finish();
  }

  /// Renders the command at [index]. Returns the index of the next token to
  /// render and where the text after this command starts.

  ({int index, int textStart}) _render(
    CommandContext ctx,
    List<CommandToken> tokens,
    int index,
  ) {
    final token = tokens[index];
    var next = (index: index + 1, textStart: token.end);

    try {
      if (token.error != null) throw CommandError(token.error!);

      final found = findCommand(token.name);
      final definition = found.definition;

      switch (found.part) {
        case CommandPart.end:
          throw CommandError(
            '"%% ${token.name}" has no matching '
            '"%% ${definition.name}-Begin".',
          );

        case CommandPart.begin:
          final end = _matchingEnd(tokens, index, definition.name);
          if (end == null) {
            throw CommandError(
              '"%% ${token.name}" has no matching '
              '"%% ${definition.name}-End".',
            );
          }
          next = (index: end + 1, textStart: tokens[end].end);
          final body = content.substring(token.end, tokens[end].start);
          definition.render(
            ctx,
            Invocation(bindArguments(definition, token.args), body: body),
          );

        case CommandPart.oneLine:
          definition.render(
            ctx,
            Invocation(bindArguments(definition, token.args)),
          );
      }
    } on CommandError catch (e) {
      ctx.page.add(CommandErrorBox(source: token.raw, message: e.message));
    }

    return next;
  }

  /// Goes over the whole document before anything is rendered: declares
  /// every input, so that commands may refer to inputs further down, and
  /// runs every command's `prepare` step. `%%` lines in the body of a block
  /// that does not run its body, such as a description, are skipped.
  /// Problems are ignored here; they are reported when rendering.

  void _prepare(List<CommandToken> tokens) {
    for (int i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      if (token.error != null) continue;
      try {
        final found = findCommand(token.name);
        if (found.part == CommandPart.end) continue;
        final definition = found.definition;

        int? end;
        var body = '';
        if (found.part == CommandPart.begin) {
          end = _matchingEnd(tokens, i, definition.name);
          if (end == null) continue;
          body = content.substring(token.end, tokens[end].start);
        }
        final call = Invocation(
          bindArguments(definition, token.args),
          body: body,
        );

        final input = definition.input;
        final name = call['name']?.trim();
        if (input != null && name != null && isIdentifier(name)) {
          state.declare(name, input);
        }
        definition.prepare?.call(state, call);

        if (end != null && !definition.parsesBody) i = end;
      } on CommandError {
        continue;
      }
    }
  }

  /// Index of the `-End` token that closes the block opened at [begin].
  /// Blocks of the same name may nest.

  int? _matchingEnd(List<CommandToken> tokens, int begin, String name) {
    int depth = 0;
    for (int i = begin; i < tokens.length; i++) {
      final edge = _blockEdge(tokens[i]);
      if (edge == null || edge.name != name) continue;
      depth += edge.isBegin ? 1 : -1;
      if (depth == 0) return i;
    }
    return null;
  }

  /// The block name of a `-Begin` or `-End` token, or null for anything else.

  ({String name, bool isBegin})? _blockEdge(CommandToken token) {
    if (token.error != null) return null;
    try {
      final found = findCommand(token.name);
      if (found.part == CommandPart.oneLine) return null;
      return (
        name: found.definition.name,
        isBegin: found.part == CommandPart.begin,
      );
    } on CommandError {
      return null;
    }
  }

  /// Parses the body of a block with a nested parser. Inputs inside a
  /// section [sectionId] learn which sections enclose them.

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

  void _addText(PageAccumulator page, int start, int end) {
    if (end <= start) return;
    final text = content.substring(start, end);
    if (text.trim().isNotEmpty) page.add(MarkdownText(data: text));
  }
}

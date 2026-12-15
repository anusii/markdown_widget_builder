/// Block commands: menus, descriptions, rows and cells.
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
import 'package:markdown_widget_builder/src/commands/input_commands.dart'
    show yesOrNo;
import 'package:markdown_widget_builder/src/commands/record_commands.dart'
    show colourOf;
import 'package:markdown_widget_builder/src/logic/review.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/model/cell_width.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/widgets/conditional_section.dart';
import 'package:markdown_widget_builder/src/widgets/description_box.dart';
import 'package:markdown_widget_builder/src/widgets/group_box.dart';
import 'package:markdown_widget_builder/src/widgets/menu_widget.dart';
import 'package:markdown_widget_builder/src/widgets/note_box.dart';
import 'package:markdown_widget_builder/src/widgets/popup_button.dart';
import 'package:markdown_widget_builder/src/widgets/row_layout.dart';

/// Blocks written as `%% Name-Begin` ... `%% Name-End`. Each wraps several
/// lines of content or a list. `Dropdown`, the block form of `Button` and
/// the conditional sections `Hidden` and `Show` are defined with the other
/// inputs, buttons and logic commands.

final List<CommandDefinition> blockCommands = [
  const CommandDefinition.block('Menu', render: _renderMenu),
  CommandDefinition.block(
    'Description',
    render: (ctx, call) => ctx.page.add(DescriptionBox(content: call.body)),
  ),
  CommandDefinition.block(
    'Popup',
    params: const [
      ParamSpec('label', fallback: '?'),
      ParamSpec('title', fallback: 'Help'),
      ParamSpec('close', fallback: 'Close'),
    ],
    render: (ctx, call) => ctx.page.add(
      PopupButton(
        label: call['label']!,
        title: call['title']!,
        content: call.body,
        close: call['close']!,
      ),
    ),
  ),
  const CommandDefinition.block(
    'Review',
    params: [
      ParamSpec('name', required: true),
      ParamSpec('title', fallback: 'Review'),
      ParamSpec('yes', fallback: 'Continue'),
      ParamSpec('no', fallback: 'Cancel'),
    ],
    prepare: _prepareReview,
    render: _renderReview,
  ),
  const CommandDefinition.block(
    'Group',
    params: [
      ParamSpec('title'),
      ParamSpec('colour'),
      ParamSpec('collapsed', fallback: 'no'),
    ],
    parsesBody: true,
    render: _renderGroup,
  ),
  const CommandDefinition.block(
    'Note',
    params: [ParamSpec('style', fallback: 'plain')],
    render: _renderNote,
  ),
  const CommandDefinition.block(
    'Row',
    params: [
      ParamSpec('gap', fallback: '16'),
      ParamSpec('align', fallback: 'top'),
    ],
    parsesBody: true,
    render: _renderRow,
  ),
  const CommandDefinition.block(
    'Cell',
    params: [ParamSpec('width', fallback: 'auto')],
    parsesBody: true,
    render: _renderCell,
  ),
];

/// A menu of the `## Title` sections below it. At the top level, the menu
/// ends the page: the sections are opened through it.

void _renderMenu(CommandContext ctx, Invocation call) {
  ctx.page.add(
    MenuWidget(
      menuContent: call.body,
      fullContent: ctx.config.fullContent,
      onMenuItemSelected: (title, content) =>
          ctx.config.onMenuItemSelected?.call(title, content),
    ),
  );
  if (ctx.isTopLevel) ctx.stop();
}

/// Questions in a titled box, on a background of `colour` if given, which
/// may be folded away. The title may show answers, as `{name}`.

void _renderGroup(CommandContext ctx, Invocation call) {
  final title = ValueTemplate(call['title'] ?? '');
  ctx.requireInputs(title.names);
  ctx.state.watch(title.names);
  final widgets = _onePage(ctx.parseNested(call.body), 'Group');
  ctx.page.add(
    GroupBox(
      title: title.render(ctx.state).trim(),
      colour: colourOf(call, 'colour'),
      collapsed: yesOrNo(call, 'collapsed'),
      children: widgets,
    ),
  );
}

/// Markdown that shows answers as they change, written `{name}` as in a
/// review: `plain`, or in a box for `info`, `warning` or `error`.

void _renderNote(CommandContext ctx, Invocation call) {
  final style =
      NoteStyle.parse(call['style']!) ??
      (throw CommandError(
        'Unknown note style "${call['style']}". Use plain, info, warning '
        'or error.',
      ));
  final content = ValueTemplate(call.body);
  ctx.requireInputs(content.names);
  ctx.state.watch(content.names);
  ctx.page.add(NoteBox(content: content.render(ctx.state), style: style));
}

/// Widgets side by side. Each widget in the body is one item of the row;
/// a `%% Cell` block groups widgets into one item and sets its width, and
/// a `%% Spacer` adds blank space.

void _renderRow(CommandContext ctx, Invocation call) {
  final gap = call.pixels('gap')!;
  final align = _verticalAlignment(call);
  final widgets = _onePage(ctx.parseNested(call.body, inRow: true), 'Row');
  if (widgets.isEmpty) {
    throw const CommandError(
      'A row needs at least one widget between "%% Row-Begin" and '
      '"%% Row-End".',
    );
  }

  final items = <RowItem>[];
  for (final widget in widgets) {
    switch (widget) {
      case RowCell(:final width, :final child):
        items.add(RowItem(width, child));
      case RowSpacer(:final width):
        items.add(RowItem(width));
      // A section takes room in the row only while it is open.
      case ConditionalSection(:final isOpen):
        items.add(RowItem(const AutoWidth(), widget, isOpen));
      default:
        items.add(RowItem(const AutoWidth(), widget));
    }
  }

  final percent = items
      .map((item) => item.width)
      .whereType<PercentWidth>()
      .fold<double>(0, (sum, width) => sum + width.percent);
  if (percent > 100) {
    throw CommandError(
      'The percentage widths in this row add up to '
      '${formatNumber(percent)}%, more than 100%.',
    );
  }

  ctx.page.add(RowLayout(items: items, gap: gap, align: align));
}

/// Several widgets stacked in one item of a row, at the width given.

void _renderCell(CommandContext ctx, Invocation call) {
  if (!ctx.inRow) {
    throw const CommandError(
      '"%% Cell-Begin" can be used only directly inside a row, between '
      '"%% Row-Begin" and "%% Row-End".',
    );
  }
  final width = call.width('width')!;
  final widgets = _onePage(ctx.parseNested(call.body), 'Cell');
  ctx.page.add(
    RowCell(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: widgets,
      ),
    ),
  );
}

/// The widgets of [pages], which must not contain a page break, since a
/// row cannot be split across pages.

List<Widget> _onePage(List<List<Widget>> pages, String block) {
  if (pages.length > 1) {
    throw CommandError(
      '"%% PageBreak" cannot be used between "%% $block-Begin" and '
      '"%% $block-End".',
    );
  }
  return pages.isEmpty ? const [] : pages.single;
}

/// The vertical alignment in `align`: `top`, `center` or `bottom`.

CrossAxisAlignment _verticalAlignment(Invocation call) {
  final value = call['align']!;
  return switch (value.trim()) {
    'top' => CrossAxisAlignment.start,
    'center' => CrossAxisAlignment.center,
    'bottom' => CrossAxisAlignment.end,
    _ => throw CommandError(
      'Unknown alignment "$value". Use top, center or bottom.',
    ),
  };
}

/// A `%% Review` is found before anything is rendered, so that a button
/// above it may name it.

void _prepareReview(SurveyState state, Invocation call) => state.defineReview(
  Review(
    name: call['name']!.trim(),
    content: ValueTemplate(call.body),
    title: call['title']!,
    yes: call['yes']!,
    no: call['no']!,
  ),
);

/// A review shows nothing where it is written: it only checks the answers
/// and formats it refers to.

void _renderReview(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final review = ctx.state.reviewNamed(name)!;
  ctx.requireInputs(review.content.names);
  for (final MapEntry(key: input, value: formats)
      in review.content.formats.entries) {
    // The formats of some inputs, such as the fields of a dropdown's
    // options or the questions of a repeat, depend on what they hold.

    final offered = valueFormats[ctx.state.declaredType(input)];
    if (offered == null) continue;
    for (final format in formats) {
      if (!offered.contains(format)) {
        throw CommandError(
          '"$input" has no format "$format"; use ${offered.join(', ')}.',
        );
      }
    }
  }
}

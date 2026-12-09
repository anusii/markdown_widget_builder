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
import 'package:markdown_widget_builder/src/model/cell_width.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/widgets/conditional_section.dart';
import 'package:markdown_widget_builder/src/widgets/description_box.dart';
import 'package:markdown_widget_builder/src/widgets/menu_widget.dart';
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

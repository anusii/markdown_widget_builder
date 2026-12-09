/// Block commands: menus, descriptions and hidden sections.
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
import 'package:markdown_widget_builder/src/widgets/description_box.dart';
import 'package:markdown_widget_builder/src/widgets/menu_widget.dart';
import 'package:markdown_widget_builder/src/widgets/row_layout.dart';

/// Blocks written as `%% Name-Begin` ... `%% Name-End`. Each wraps several
/// lines of content or a list. `Dropdown` and the block form of `Button` are
/// defined with the other inputs and buttons.

final List<CommandDefinition> blockCommands = [
  const CommandDefinition.block('Menu', render: _renderMenu),
  CommandDefinition.block(
    'Description',
    render: (ctx, call) => ctx.page.add(DescriptionBox(content: call.body)),
  ),
  const CommandDefinition.block(
    'Hidden',
    params: [ParamSpec('id', required: true)],
    render: _renderHidden,
  ),
  const CommandDefinition.block(
    'Row',
    params: [
      ParamSpec('gap', fallback: '16'),
      ParamSpec('align', fallback: 'top'),
    ],
    render: _renderRow,
  ),
  const CommandDefinition.block(
    'Cell',
    params: [ParamSpec('width', fallback: 'auto')],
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

/// A section shown only while an option linked to its id is selected.

void _renderHidden(CommandContext ctx, Invocation call) {
  final id = call.identifier('id');
  ctx.page.add(
    Visibility(
      visible: ctx.state.isOpen(id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final page in ctx.parseNested(call.body, hiddenId: id)) ...page,
        ],
      ),
    ),
  );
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
      // A closed hidden section takes no room in the row.
      case Visibility(visible: false):
        break;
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
      '${_formatNumber(percent)}%, more than 100%.',
    );
  }

  if (items.isNotEmpty) {
    ctx.page.add(RowLayout(items: items, gap: gap, align: align));
  }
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

/// [value] without a trailing `.0`, e.g. `120` rather than `120.0`.

String _formatNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();

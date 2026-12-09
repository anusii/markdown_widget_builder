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
import 'package:markdown_widget_builder/src/widgets/description_box.dart';
import 'package:markdown_widget_builder/src/widgets/menu_widget.dart';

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
        children: ctx.parseHidden(id, call.body),
      ),
    ),
  );
}

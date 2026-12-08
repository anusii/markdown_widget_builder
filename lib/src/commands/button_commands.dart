/// Commands for buttons that save, submit or hand over responses.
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
import 'package:markdown_widget_builder/src/constants/pkg.dart'
    show defaultButtonText;
import 'package:markdown_widget_builder/src/model/button_action.dart';
import 'package:markdown_widget_builder/src/parser/list_parsing.dart';
import 'package:markdown_widget_builder/src/widgets/button_widget.dart';

const List<ParamSpec> _buttonParams = [
  ParamSpec('label', fallback: defaultButtonText),
  ParamSpec('type', fallback: 'save'),
  ParamSpec('target'),
];

/// Buttons that save, submit or hand over the responses.
///
/// `%% Button(...)` requires nothing. A `Button-Begin` ... `Button-End` block
/// lists the inputs that must be answered first, one per line.

final List<CommandDefinition> buttonCommands = [
  CommandDefinition(
    'Button',
    params: _buttonParams,
    render: (ctx, call) => _renderButton(ctx, call, const []),
  ),
  CommandDefinition.block(
    'Button',
    params: _buttonParams,
    prepare: (state, call) =>
        state.requiredNames.addAll(parseNameList(call.body)),
    render: (ctx, call) => _renderButton(ctx, call, parseNameList(call.body)),
  ),
];

void _renderButton(
  CommandContext ctx,
  Invocation call,
  List<String> requiredNames,
) {
  final action = ButtonAction.parse(call['type']!);
  if (action == null) {
    throw CommandError(
      'Unknown button type "${call['type']}". '
      'Use save, submit or callback.',
    );
  }

  ctx.page.add(
    ButtonWidget(
      label: call['label']!,
      action: action,
      target: call['target'],
      requiredNames: requiredNames,
      state: ctx.state,
      config: ctx.config,
      onValidated: ctx.rebuild,
    ),
  );
}

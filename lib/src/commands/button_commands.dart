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
import 'package:markdown_widget_builder/src/commands/logic_commands.dart';
import 'package:markdown_widget_builder/src/constants/pkg.dart'
    show defaultButtonText;
import 'package:markdown_widget_builder/src/logic/assignment.dart';
import 'package:markdown_widget_builder/src/logic/condition_parser.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/model/button_action.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/widgets/button_widget.dart';

const List<ParamSpec> _buttonParams = [
  ParamSpec('label', fallback: defaultButtonText),
  ParamSpec('type', fallback: 'save'),
  ParamSpec('target'),
  ParamSpec('confirm'),
  ParamSpec('when'),
  ParamSpec('title'),
  ParamSpec('yes'),
  ParamSpec('no'),
  ParamSpec('style'),
  ParamSpec('mark', fallback: 'yes'),
  ParamSpec('review'),
  ParamSpec('message'),
];

/// Buttons that save, submit or hand over the responses, or give answers.
///
/// `%% Button(...)` requires nothing. A `Button-Begin` ... `Button-End` block
/// lists the inputs that must be answered first, one per line, and the
/// answers to give when it is pressed, one `name = value` per line.

final List<CommandDefinition> buttonCommands = [
  CommandDefinition(
    'Button',
    params: _buttonParams,
    render: (ctx, call) => _renderButton(ctx, call, const [], const []),
  ),
  CommandDefinition.block(
    'Button',
    params: _buttonParams,
    prepare: _prepareButton,
    render: (ctx, call) {
      final (:required, :assignments) = actionListOf(call);
      _renderButton(ctx, call, required, assignments);
    },
  ),
];

/// Marks the inputs a button requires, unless it says `mark=no`, so that
/// they show "(Required)" from the start.

void _prepareButton(SurveyState state, Invocation call) {
  if (call['mark']?.trim() == 'no') return;
  try {
    state.requiredNames.addAll(parseActionList(call.body).required);
  } on ConditionFormatException {
    // The render reports it.
  }
}

void _renderButton(
  CommandContext ctx,
  Invocation call,
  List<String> requiredNames,
  List<Assignment> assignments,
) {
  final action = ButtonAction.parse(call['type']!);
  if (action == null) {
    throw CommandError(
      'Unknown button type "${call['type']}". '
      'Use save, submit, callback or set.',
    );
  }
  final style = ButtonStyleName.parse(call['style']);
  if (call['style'] != null && style == null) {
    throw CommandError(
      'Unknown button style "${call['style']}". '
      'Use primary, secondary, success or danger.',
    );
  }
  if (!{'yes', 'no'}.contains(call['mark']!.trim())) {
    throw CommandError('"mark" must be yes or no, not "${call['mark']}".');
  }
  checkAssignments(ctx, assignments);
  final reviewName = call['review']?.trim();
  final review = reviewName == null ? null : ctx.state.reviewNamed(reviewName);
  if (reviewName != null && review == null) {
    throw CommandError('No %% Review is named "$reviewName".');
  }
  final message = call['message'] == null
      ? null
      : ValueTemplate(call['message']!);
  if (message != null) ctx.requireInputs(message.names);
  ctx.page.add(
    ButtonWidget(
      label: call['label']!,
      action: action,
      target: call['target'],
      requiredNames: requiredNames,
      assignments: assignments,
      confirmation: confirmationOf(ctx, call),
      review: review,
      message: message,
      style: style,
      state: ctx.state,
      config: ctx.config,
      onValidated: ctx.rebuild,
    ),
  );
}

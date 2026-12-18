/// Commands that link widgets: conditional sections, rules and confirmations.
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
import 'package:markdown_widget_builder/src/logic/assignment.dart';
import 'package:markdown_widget_builder/src/logic/condition_parser.dart';
import 'package:markdown_widget_builder/src/logic/confirmation.dart';
import 'package:markdown_widget_builder/src/logic/set_rule.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/widgets/conditional_section.dart';

/// Sections shown only under some condition, rules that fill in inputs from
/// other answers, and questions that confirm a change to an answer.
///
/// All of them are declarative: they state how widgets relate, and the
/// survey state works out the effect whenever an answer changes.

final List<CommandDefinition> logicCommands = [
  const CommandDefinition.block(
    'Hidden',
    params: [ParamSpec('id', required: true)],
    parsesBody: true,
    render: _renderHidden,
  ),
  const CommandDefinition.block(
    'Show',
    params: [ParamSpec('when', required: true)],
    parsesBody: true,
    render: _renderShow,
  ),
  const CommandDefinition(
    'Confirm',
    params: [
      ParamSpec('name', required: true),
      ParamSpec('message', required: true),
      ParamSpec('when'),
      ParamSpec('title'),
      ParamSpec('yes'),
      ParamSpec('no'),
    ],
    render: _renderConfirm,
  ),
  const CommandDefinition(
    'Set',
    params: [
      ParamSpec('name', required: true),
      ParamSpec('value', required: true),
      ParamSpec('when'),
    ],
    render: _renderSet,
  ),
];

/// A section opened by the options that name its id with `hidden=`.

void _renderHidden(CommandContext ctx, Invocation call) =>
    _addSection(ctx, call.identifier('id'), call.body);

/// A section shown while its condition holds.

void _renderShow(CommandContext ctx, Invocation call) {
  final when = call.condition('when')!;
  ctx.requireInputs(when.names);
  _addSection(ctx, ctx.state.addSection(when), call.body);
}

void _addSection(CommandContext ctx, String id, String body) {
  ctx.page.add(
    ConditionalSection(
      isOpen: () => ctx.state.isOpen(id),
      children: [
        for (final page in ctx.parseNested(body, sectionId: id)) ...page,
      ],
    ),
  );
}

/// A rule that sets an input when the inputs it reads change. It shows
/// nothing.

void _renderSet(CommandContext ctx, Invocation call) {
  final target = call.identifier('name');
  final value = ValueTemplate(call['value']!);
  final when = call.condition('when');
  ctx.requireInputs([target, ...?when?.names, ...value.names]);

  final rule = SetRule(
    target: target,
    value: value,
    when: when,
    sectionPath: ctx.sectionPath,
  );
  if (rule.triggers.isEmpty) {
    throw const CommandError(
      'Nothing would set off this rule. Give a condition in "when", or '
      'refer to another input in "value" as {name}.',
    );
  }
  if (rule.triggers.contains(target)) {
    throw CommandError(
      'A rule that sets "$target" cannot depend on "$target" itself.',
    );
  }
  if (value.isLiteral) _checkValue(ctx.state.declaredType(target)!, value);

  ctx.state.addRule(rule);
}

/// Checks a value that refers to no input against the type of its target,
/// so that a mistake is reported where it is written rather than ignored
/// when the rule runs.

void _checkValue(InputType type, ValueTemplate value) {
  final error = valueError(type, value);
  if (error != null) throw CommandError(error);
}

/// Why [value], which refers to no input, cannot be given to an input of
/// [type], or null when it can. The message starts with [subject].

String? valueError(
  InputType type,
  ValueTemplate value, {
  String subject = 'A rule cannot',
}) {
  if (!value.isLiteral || valueFromText(type, value.source) != null) {
    return null;
  }
  return '$subject set %% ${type.command} to "${value.source}": '
      'give ${expectedText(type, orClear: true)}.';
}

/// Checks the answers a button or timer sets when it is pressed or starts:
/// each must name an input, and a value that refers to no input must suit
/// it.

void checkAssignments(CommandContext ctx, List<Assignment> assignments) {
  for (final each in assignments) {
    ctx.requireInputs([each.name, ...each.names]);
    final error = valueError(
      ctx.state.declaredType(each.name)!,
      each.value,
      subject: 'Cannot',
    );
    if (error != null) throw CommandError(error);
  }
}

/// The list of a button or timer block: the inputs it requires and the
/// answers it sets. See [parseActionList].

({List<String> required, List<Assignment> assignments}) actionListOf(
  Invocation call,
) {
  try {
    return parseActionList(call.body);
  } on ConditionFormatException catch (e) {
    throw CommandError('Invalid condition in the list: ${e.message}');
  }
}

/// The question in the parameter of [call] named [message] (`confirm` by
/// default) and its `when`, `title`, `yes`, `no` and `style` parameters,
/// or null when that parameter is omitted. [title] stands in for an omitted
/// `title`.

Confirmation? confirmationOf(
  CommandContext ctx,
  Invocation call, {
  String message = 'confirm',
  String title = 'Are you sure?',
}) {
  final text = call[message];
  if (text == null) {
    if (call['when'] != null) {
      throw CommandError(
        '"when" says when to ask; give the question in "$message".',
      );
    }
    return null;
  }
  final when = call.condition('when');
  if (when != null) ctx.requireInputs(when.names);
  return Confirmation(
    message: text,
    when: when,
    title: call['title'] ?? title,
    yes: call['yes'] ?? 'Continue',
    no: call['no'] ?? 'Cancel',
    destructive: call['style']?.trim() == 'danger',
  );
}

/// `%% Confirm`: a question asked before input `name` changes while `when`
/// holds. If the user says no, the answer stays as it was.

void _renderConfirm(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  ctx.requireInputs([name]);
  ctx.state.addConfirmation(
    name,
    confirmationOf(ctx, call, message: 'message', title: 'Change $name?')!,
  );
}

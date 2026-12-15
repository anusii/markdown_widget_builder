/// Commands for radio buttons and checkboxes.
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
import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/model/group_option.dart';
import 'package:markdown_widget_builder/src/model/input_info.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/widgets/checkbox_group.dart';
import 'package:markdown_widget_builder/src/widgets/radio_group.dart';
import 'package:markdown_widget_builder/src/widgets/required_field.dart';

const List<ParamSpec> _optionParams = [
  ParamSpec('name', required: true),
  ParamSpec('value', required: true),
  ParamSpec('label'),
  ParamSpec('hidden'),
  ParamSpec('checked', fallback: 'no'),
  ParamSpec('horizontal', fallback: 'no'),
];

/// Radio buttons and checkboxes. Each command adds one option; consecutive
/// options with the same name form one group.

final List<CommandDefinition> optionCommands = [
  CommandDefinition(
    'Radio',
    params: _optionParams,
    input: InputType.radio,
    render: (ctx, call) => _addOption(ctx, call, InputType.radio),
  ),
  CommandDefinition(
    'Checkbox',
    params: _optionParams,
    input: InputType.checkbox,
    render: (ctx, call) => _addOption(ctx, call, InputType.checkbox),
  ),
];

void _addOption(CommandContext ctx, Invocation call, InputType type) {
  final name = call.identifier('name');
  final value = call.text('value');
  final hidden = call['hidden'] == null ? null : call.identifier('hidden');

  ctx
      .registerInput(
        name,
        type,
        initial: type == InputType.checkbox ? <String>{} : null,
      )
      .addChoice(Choice(value));

  // The section opens while this option is chosen (or ticked).

  if (hidden != null) {
    ctx.state.linkSection(hidden, Comparison(name, Comparator.equal, [value]));
  }

  ctx.page.addToGroup(
    '${type.command}:$name',
    GroupOption(
      value: value,
      label: call['label'] ?? value,
      checked: yesOrNo(call, 'checked'),
      horizontal: yesOrNo(call, 'horizontal'),
    ),
    (options) {
      // Options marked `checked=yes` are the answer to begin with.

      final checked = [
        for (final option in options)
          if (option.checked) option.value,
      ];
      if (checked.isNotEmpty) {
        ctx.state.applyDefault(
          name,
          type == InputType.radio ? checked.first : checked.toSet(),
        );
      }
      return type == InputType.radio
          ? _radioGroup(ctx, name, options)
          : _checkboxGroup(ctx, name, options);
    },
  );
}

Widget _radioGroup(CommandContext ctx, String name, List<GroupOption> options) {
  return RequiredField.of(
    ctx.state,
    name,
    child: RadioGroupField(
      key: ctx.inputKey(name),
      options: options,
      selectedValue: ctx.state.valueOf<String>(name),
      horizontal: options.any((option) => option.horizontal),
      onChanged: (selected) => ctx.change(name, selected),
    ),
  );
}

Widget _checkboxGroup(
  CommandContext ctx,
  String name,
  List<GroupOption> options,
) {
  return RequiredField.of(
    ctx.state,
    name,
    child: CheckboxGroup(
      key: ctx.inputKey(name),
      options: options,
      selectedValues: ctx.state.valueOf<Set<String>>(name)!,
      horizontal: options.any((option) => option.horizontal),
      onChanged: (selected) => ctx.change(name, selected),
    ),
  );
}

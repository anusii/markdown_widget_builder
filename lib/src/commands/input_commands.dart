/// Commands for text boxes, date pickers, dropdowns and sliders.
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
import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/model/input_info.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/parser/list_parsing.dart';
import 'package:markdown_widget_builder/src/widgets/calendar_field.dart';
import 'package:markdown_widget_builder/src/widgets/dropdown_widget.dart';
import 'package:markdown_widget_builder/src/widgets/input_field.dart';
import 'package:markdown_widget_builder/src/widgets/required_field.dart';
import 'package:markdown_widget_builder/src/widgets/slider_widget.dart';

const ParamSpec _name = ParamSpec('name', required: true);

/// Text shown inside the field's border.

const ParamSpec _label = ParamSpec('label');

/// Text boxes, date pickers, dropdowns and sliders.

final List<CommandDefinition> inputCommands = [
  CommandDefinition(
    'InputSL',
    params: const [_name, _label],
    input: InputType.inputSL,
    render: (ctx, call) => _renderText(ctx, call, InputType.inputSL),
  ),
  CommandDefinition(
    'InputML',
    params: const [_name, _label],
    input: InputType.inputML,
    render: (ctx, call) => _renderText(ctx, call, InputType.inputML),
  ),
  const CommandDefinition(
    'Calendar',
    params: [_name, _label],
    input: InputType.calendar,
    render: _renderCalendar,
  ),
  // A block, like `Menu`, because its options are a list.
  const CommandDefinition.block(
    'Dropdown',
    params: [_name, _label, ParamSpec('parent')],
    input: InputType.dropdown,
    render: _renderDropdown,
  ),
  const CommandDefinition(
    'Slider',
    params: [
      _name,
      ParamSpec('min', fallback: '0'),
      ParamSpec('max', fallback: '100'),
      ParamSpec('value'),
      ParamSpec('step', fallback: '1'),
    ],
    input: InputType.slider,
    render: _renderSlider,
  ),
];

void _renderText(CommandContext ctx, Invocation call, InputType type) {
  final name = call.identifier('name');
  final label = call['label'];
  ctx.registerInput(name, type, initial: '', label: label);
  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: InputField(
        label: label,
        initialValue: ctx.state.valueOf<String>(name),
        isMultiLine: type == InputType.inputML,
        onChanged: (value) => ctx.update(name, value, always: false),
      ),
    ),
  );
}

void _renderCalendar(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final label = call['label'];
  ctx.registerInput(name, InputType.calendar, label: label);
  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: CalendarField(
        label: label,
        initialDate: ctx.state.valueOf<DateTime>(name),
        onDateSelected: (date) => ctx.update(name, date),
      ),
    ),
  );
}

void _renderDropdown(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final parent = call['parent'] == null ? null : call.identifier('parent');
  final choices = _dropdownChoices(ctx, call.body, name, parent);
  final label = call['label'];

  final info = ctx.registerInput(name, InputType.dropdown, label: label);
  choices.forEach(info.addChoice);

  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: DropdownWidget(
        label: label,
        options: info.choicesIn(ctx.state),
        value: ctx.state.valueOf<String>(name),
        onChanged: (value) => ctx.update(name, value),
      ),
    ),
  );
}

/// The options of a dropdown. With a [parent], options are grouped under
/// the values of the parent input, and a group is offered while the parent
/// has that value (for a checkbox parent: while that option is ticked).
/// Options before the first group are always offered.

List<Choice> _dropdownChoices(
  CommandContext ctx,
  String body,
  String name,
  String? parent,
) {
  if (parent == null) {
    final options = parseList(body);
    if (options.isEmpty) {
      throw const CommandError(
        'A dropdown needs its options as "- option" lines between '
        '"%% Dropdown-Begin" and "%% Dropdown-End".',
      );
    }
    return [for (final option in options) Choice(option)];
  }

  if (parent == name) {
    throw const CommandError('A dropdown cannot be its own parent.');
  }
  ctx.requireInputs([parent]);

  final items = parseGroupedList(body);
  if (items.isEmpty) {
    throw CommandError(
      'A dropdown with a parent needs a line for each value of "$parent", '
      'followed by its options as "- option" lines.',
    );
  }
  return [
    for (final (:group, :item) in items)
      Choice(
        item,
        group == null ? null : Comparison(parent, Comparator.equal, [group]),
      ),
  ];
}

void _renderSlider(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final min = call.number('min')!;
  final max = call.number('max')!;
  final step = call.number('step')!;
  final initial = call.number('value') ?? min;

  if (max <= min) throw const CommandError('"max" must be greater than "min".');
  if (step <= 0) throw const CommandError('"step" must be greater than 0.');
  if (initial < min || initial > max) {
    throw const CommandError('"value" must be between "min" and "max".');
  }

  ctx.registerInput(name, InputType.slider, initial: initial)
    ..min = min
    ..max = max;
  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: SliderWidget(
        value: ctx.state.valueOf<double>(name)!,
        min: min,
        max: max,
        step: step,
        onChanged: (value) => ctx.update(name, value),
      ),
    ),
  );
}

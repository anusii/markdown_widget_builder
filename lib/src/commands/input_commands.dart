/// Commands for inputs such as text boxes, date pickers, dropdowns and sliders.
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

import 'package:flutter/widgets.dart' show Offstage, TickerMode;

import 'package:markdown_widget_builder/src/commands/command.dart';
import 'package:markdown_widget_builder/src/commands/dropdown_command.dart';
import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/model/location_value.dart';
import 'package:markdown_widget_builder/src/widgets/calendar_field.dart';
import 'package:markdown_widget_builder/src/widgets/input_field.dart';
import 'package:markdown_widget_builder/src/widgets/location_field.dart';
import 'package:markdown_widget_builder/src/widgets/number_field.dart';
import 'package:markdown_widget_builder/src/widgets/required_field.dart';
import 'package:markdown_widget_builder/src/widgets/slider_widget.dart';
import 'package:markdown_widget_builder/src/widgets/time_field.dart';

const ParamSpec _name = ParamSpec('name', required: true);

/// Text shown inside the field's border.

const ParamSpec _label = ParamSpec('label');

/// Text boxes, date and time pickers, dropdowns, numbers, locations, sliders
/// and variables.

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
    params: [_name, _label, ParamSpec('value')],
    input: InputType.calendar,
    render: _renderCalendar,
  ),
  // A block, like `Menu`, because its options are a list.
  const CommandDefinition.block(
    'Dropdown',
    params: [
      _name,
      _label,
      ParamSpec('parent'),
      ParamSpec('value'),
      ParamSpec('search', fallback: 'no'),
    ],
    input: InputType.dropdown,
    render: renderDropdown,
  ),
  const CommandDefinition(
    'Time',
    params: [_name, _label, ParamSpec('date'), ParamSpec('value')],
    input: InputType.time,
    render: _renderTime,
  ),
  const CommandDefinition(
    'Variable',
    params: [
      _name,
      ParamSpec('value'),
      ParamSpec('output', fallback: 'yes'),
      ParamSpec('calculate'),
    ],
    input: InputType.variable,
    render: _renderVariable,
  ),
  const CommandDefinition(
    'Number',
    params: [
      _name,
      _label,
      ParamSpec('min'),
      ParamSpec('max'),
      ParamSpec('type', fallback: 'integer'),
      ParamSpec('step', fallback: '1'),
      ParamSpec('value'),
      ParamSpec('spinner', fallback: 'no'),
    ],
    input: InputType.number,
    render: _renderNumber,
  ),
  const CommandDefinition(
    'Location',
    params: [
      _name,
      _label,
      ParamSpec('auto', fallback: 'no'),
      ParamSpec('show', fallback: 'yes'),
    ],
    input: InputType.location,
    render: _renderLocation,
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
  ctx.registerInput(name, type, initial: '', label: label).format = _textFormat;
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
  ctx.registerInput(
    name,
    InputType.calendar,
    initial: _initial(ctx, call, InputType.calendar),
    label: label,
  );
  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: CalendarField(
        key: ctx.inputKey(name),
        label: label,
        initialDate: ctx.state.valueOf<DateTime>(name),
        onDateSelected: (date) => ctx.change(name, date),
      ),
    ),
  );
}

void _renderSlider(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final min = call.number('min')!;
  final max = call.number('max')!;
  final step = call.positiveNumber('step')!;
  final initial = call.number('value') ?? min;

  if (max <= min) throw const CommandError('"max" must be greater than "min".');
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

/// A time of day, typed as HH:MM or set to now with the clock button, which
/// sets the calendar named by `date` to today as well.

void _renderTime(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final label = call['label'];
  final date = call['date'] == null ? null : call.identifier('date');
  if (date != null) {
    ctx.requireInputs([date]);
    final type = ctx.state.declaredType(date);
    if (type != InputType.calendar) {
      throw CommandError(
        '"date" must name a %% Calendar, not %% ${type!.command} "$date".',
      );
    }
  }
  ctx.registerInput(
    name,
    InputType.time,
    initial: _initial(ctx, call, InputType.time) ?? '',
    label: label,
  );
  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: TimeField(
        label: label,
        value: ctx.state.valueOf<String>(name) ?? '',
        onChanged: (value) => ctx.update(name, value, always: false),
        onNow: () {
          final now = DateTime.now();
          if (date != null) {
            ctx.state.update(date, DateTime(now.year, now.month, now.day));
          }
          ctx.update(name, timeOf(now));
        },
      ),
    ),
  );
}

/// A number typed in, kept as the text typed. The output gives it as a
/// number, a whole number for `type=integer`. Text that is not a number, a
/// number that is not whole for `type=integer`, or one outside `min` and
/// `max`, is a problem that stops a button saving.

void _renderNumber(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final label = call['label'];
  final min = call.number('min');
  final max = call.number('max');
  final step = call.positiveNumber('step')!;
  final spinner = yesOrNo(call, 'spinner');
  final integer = call.choice('type', const {
    'integer': true,
    'decimal': false,
  })!;
  if (min != null && max != null && max < min) {
    throw const CommandError('"max" must not be less than "min".');
  }

  String? check(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final number = double.tryParse(trimmed);
    final what = label ?? name;
    if (number == null || !number.isFinite) return '$what must be a number.';
    if (integer && number != number.roundToDouble()) {
      return '$what must be a whole number.';
    }
    if (min != null && number < min) {
      return '$what must be at least ${formatNumber(min)}.';
    }
    if (max != null && number > max) {
      return '$what must be at most ${formatNumber(max)}.';
    }
    return null;
  }

  final info = ctx.registerInput(
    name,
    InputType.number,
    initial: '',
    label: label,
  );
  info
    ..toResponse = (value, _) {
      final number = double.tryParse('${value ?? ''}'.trim());
      if (number == null || !number.isFinite) return null;
      return integer && number == number.roundToDouble()
          ? number.toInt()
          : number;
    }
    ..problem = (value) => check('${value ?? ''}');

  // A starting value, which may be picked at random, as `{random:1-25}`.

  final start = _startingText(ctx, call, 'a number or {random:low-high}');
  if (start != null) {
    if (double.tryParse(start.trim()) == null) {
      throw CommandError('"value" must be a number, not "${call['value']}".');
    }
    ctx.state.applyDefault(name, start.trim());
  }

  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: NumberField(
        label: label,
        value: ctx.state.valueOf<String>(name) ?? '',
        decimal: !integer,
        step: step,
        min: min,
        max: max,
        spinner: spinner,
        check: check,
        onChanged: (value) => ctx.update(name, value, always: false),
      ),
    ),
  );
}

/// A place: found by the device, or typed in as latitude and longitude.
/// With `auto=yes` the device's location is found as soon as the input is
/// shown, while it has none. With `show=no` the input is not drawn at all,
/// so that, as Survey123 does, a form that asks for no location still
/// records where the survey was made.

void _renderLocation(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final label = call['label'];
  final auto = yesOrNo(call, 'auto');
  final show = yesOrNo(call, 'show');
  if (!show && !auto) {
    throw const CommandError(
      'A location that is not shown must be found by the device: give '
      'auto=yes with show=no.',
    );
  }
  ctx.registerInput(name, InputType.location, label: label);
  final field = LocationField(
    label: label,
    auto: auto,
    value: ctx.state.valueOf<LocationValue>(name),
    onChanged: (value) => ctx.update(name, value),
  );
  ctx.page.add(
    show
        ? RequiredField.of(ctx.state, name, child: field)
        : TickerMode(enabled: false, child: Offstage(child: field)),
  );
}

/// Text written as one of the [textFormats], such as the distinct items of
/// a list for `unique`.

String? _textFormat(Object? value, String format, ConditionScope _) =>
    formatText(valueText(value), format);

/// A value set by `%% Set` rules or worked out with `calculate`, rather
/// than asked for. It shows nothing, and is in the output like any answer
/// unless `output=no`.

void _renderVariable(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final output = yesOrNo(call, 'output');
  final info = ctx.registerInput(
    name,
    InputType.variable,
    initial: call['value'] ?? '',
  )..format = _textFormat;

  // A value worked out afresh from other answers whenever it is read, like
  // a calculation in a Survey123 form.

  if (call['calculate'] case final String text) {
    if (call['value'] != null) {
      throw const CommandError(
        'Give a variable either a starting "value" or a "calculate", not '
        'both.',
      );
    }
    final template = ValueTemplate(text);
    if (template.names.contains(name)) {
      throw CommandError('"$name" cannot be worked out from itself.');
    }
    ctx.requireInputs(template.names);
    info
      ..compute = template.render
      ..dependsOn = template.names;
  }

  // A value kept only for the survey's own use, such as one the app gives
  // for conditions to test, is left out of the answers.

  if (!output) info.toResponse = (_, _) => null;
}

/// The value an input of [type] starts with: its `value` parameter, which
/// may be `{today}` or `{now}`, worked out when the input is first shown.

Object? _initial(CommandContext ctx, Invocation call, InputType type) {
  final expected = expectedText(type);
  final text = _startingText(ctx, call, expected);
  if (text == null) return null;
  final read = valueFromText(type, text);
  if (read == null) {
    throw CommandError(
      'Cannot start %% ${type.command} with "${call['value']}": '
      'give $expected.',
    );
  }
  return read.value;
}

/// The `value` parameter of [call] worked out, or null when it is omitted.
/// It may use `{today}`, `{now}` or `{random:1-25}`, but no input; [hint]
/// says what to give instead.

String? _startingText(CommandContext ctx, Invocation call, String hint) {
  final text = call['value'];
  if (text == null) return null;
  final template = ValueTemplate(text);
  if (template.names.isNotEmpty) {
    throw CommandError(
      'A starting "value" cannot refer to other inputs; give $hint.',
    );
  }
  return template.render(ctx.state);
}

/// Renders `%% Dropdown`: options that may depend on a parent input.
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

import 'package:flutter/widgets.dart' show KeyedSubtree;

import 'package:markdown_widget_builder/src/commands/command.dart';
import 'package:markdown_widget_builder/src/logic/condition.dart';
import 'package:markdown_widget_builder/src/model/input_info.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/parser/list_parsing.dart';
import 'package:markdown_widget_builder/src/widgets/dropdown_widget.dart';
import 'package:markdown_widget_builder/src/widgets/required_field.dart';
import 'package:markdown_widget_builder/src/widgets/search_field.dart';

/// A dropdown of the options in the body of [call], or a search field with
/// `search=yes`.

void renderDropdown(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final parent = call['parent'] == null ? null : call.identifier('parent');
  final choices = _dropdownChoices(ctx, call.body, name, parent);
  final label = call['label'];
  final search = yesOrNo(call, 'search');

  final info = ctx.registerInput(name, InputType.dropdown, label: label);
  choices.forEach(info.addChoice);

  // `{name:label}` gives the text shown for the option chosen, and
  // `{name:key}` the field `key` that goes with it.

  info.format = (value, format, scope) => format == 'label'
      ? (value is String ? info.labelOf(value) : '')
      : info.fieldOf(value is String ? value : null, format);

  final options = info.choicesIn(ctx.state);
  if (call['value'] case final String start) {
    final value = start.trim();
    if (!choices.any((choice) => choice.value == value)) {
      throw CommandError('"value" must be one of the options, not "$value".');
    }
    ctx.state.applyDefault(name, value);
  }

  final labels = info.labels;
  final value = ctx.state.valueOf<String>(name);
  ctx.page.add(
    RequiredField.of(
      ctx.state,
      name,
      child: KeyedSubtree(
        key: ctx.inputKey(name),
        child: search
            ? SearchField(
                label: label,
                options: options,
                labels: labels,
                value: value,
                onChanged: (value) => ctx.change(name, value),
              )
            : DropdownWidget(
                label: label,
                options: options,
                labels: labels,
                value: value,
                onChanged: (value) => ctx.change(name, value),
              ),
      ),
    ),
  );
}

/// The options of a dropdown, each written `value | label=Text | key=value`:
/// the value saved, the text shown and fields that go with it. With a
/// [parent], options are grouped under the values of the parent input, and
/// a group is offered while the parent has that value (for a checkbox
/// parent: while that option is ticked). Options before the first group are
/// always offered.

List<Choice> _dropdownChoices(
  CommandContext ctx,
  String body,
  String name,
  String? parent,
) {
  if (parent != null) requireParent(ctx, name, parent, what: 'dropdown');
  final items = parseListItems(body, grouped: parent != null);
  if (items.isEmpty) {
    throw CommandError(
      parent == null
          ? 'A dropdown needs its options as "- option" lines between '
                '"%% Dropdown-Begin" and "%% Dropdown-End".'
          : 'A dropdown with a parent needs a line for each value of '
                '"$parent", followed by its options as "- option" lines.',
    );
  }
  return [
    for (final (:group, :text, :fields) in items)
      Choice(
        text,
        group == null ? null : Comparison(parent!, Comparator.equal, [group]),
        fields.remove('label'),
        fields,
      ),
  ];
}

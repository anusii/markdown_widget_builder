/// Repeats: records of the same questions, and tables of them.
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
import 'package:markdown_widget_builder/src/logic/confirmation.dart';
import 'package:markdown_widget_builder/src/logic/value_template.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/input_value.dart';
import 'package:markdown_widget_builder/src/model/repeat_value.dart';
import 'package:markdown_widget_builder/src/parser/list_parsing.dart';
import 'package:markdown_widget_builder/src/utils/colour.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart';
import 'package:markdown_widget_builder/src/widgets/repeat_box.dart';

/// `%% Repeat` and `%% RepeatTable`.

final List<CommandDefinition> recordCommands = [
  const CommandDefinition.block(
    'Repeat',
    params: [
      ParamSpec('name', required: true),
      ParamSpec('label'),
      ParamSpec('colour'),
      ParamSpec('add', fallback: 'Add a record'),
      ParamSpec('keep', fallback: 'no'),
    ],
    input: InputType.repeat,
    render: _renderRepeat,
  ),
  const CommandDefinition.block(
    'RepeatTable',
    params: [
      ParamSpec('name', required: true),
      ParamSpec('empty', fallback: 'Nothing recorded yet.'),
    ],
    render: _renderRepeatTable,
  ),
];

/// The colour in parameter [key] of [call], or null when it is omitted.

Color? colourOf(Invocation call, String key) {
  final text = call[key];
  if (text == null) return null;
  return parseColour(text) ??
      (throw CommandError(
        '"$key" must be a colour written as #rrggbb, such as #eef7ec, not '
        '"$text".',
      ));
}

/// The ways `{name:format}` writes the records of a repeat, where `field`
/// names a question of the records: `count`, the number of records;
/// `list(field)`, the answers in order; `unique(field)`, the distinct
/// answers in alphabetical order; `distinct(field)`, how many distinct
/// answers there are; and `sum(field)`, the answers added up.

String? formatRecords(RepeatValue? value, String format) {
  final records = value?.filledIn ?? const <RepeatRecord>[];
  if (format == 'count') return '${records.length}';
  final match = RegExp(r'^(list|unique|distinct|sum)\((.+)\)$')
      .firstMatch(format);
  if (match == null) return null;
  final field = match.group(2)!.trim();
  final answers = [
    for (final record in records)
      if (valueText(record.state.activeValue(field)).trim() case final text
          when text.isNotEmpty)
        text,
  ];
  return switch (match.group(1)) {
    'list' => answers.join(', '),
    'unique' => distinctItems(answers.join(',')).join(', '),
    'distinct' => '${answers.toSet().length}',
    _ => formatNumber(
      answers.fold(0.0, (sum, text) => sum + (double.tryParse(text) ?? 0)),
    ),
  };
}

/// Records of the questions in the body, each answered on its own, as a
/// repeat of a Survey123 form. One record is shown at a time; a blank one
/// is shown when there are none, and only records the user has filled in
/// are output, as a list of their answers. With `keep=yes`, every record is
/// output, a blank one with whatever it starts with, as Survey123 sends the
/// first record of a repeat however little of it is answered.

void _renderRepeat(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final label = call['label'] ?? name;
  final colour = colourOf(call, 'colour');
  final keep = yesOrNo(call, 'keep');
  final state = ctx.state;
  final title = ValueTemplate(label);

  final info = ctx.registerInput(
    name,
    InputType.repeat,
    label: title.isLiteral ? label : name,
  );
  info
    ..toResponse = (value, _) {
      if (value is! RepeatValue) return null;
      final records = [
        for (final record in keep ? value.records : value.filledIn)
          record.state.responses(),
      ];
      return records.isEmpty ? null : records;
    }
    ..problem = (value) {
      if (value is! RepeatValue) return null;
      final problems = [
        for (final (index, record) in value.records.indexed)
          if (record.isFilledIn)
            for (final problem in record.state.problems())
              '${title.isLiteral ? label : name} ${index + 1}: $problem',
      ];
      return problems.isEmpty ? null : problems.join(' ');
    }
    ..format = (value, format, _) =>
        formatRecords(value is RepeatValue ? value : null, format);

  // There is always a record to show, blank to begin with.

  var value = state.valueOf<RepeatValue>(name);
  if (value == null || value.records.isEmpty) {
    value = RepeatValue([state.newRecord(name)]);
    state.replace(name, value);
  }

  // Every record is parsed, so that all their answers are known, and the
  // one shown is drawn.

  final titles = <String>[];
  List<Widget> shown = const [];
  for (final record in value.records) {
    final pages = ctx.parseRecord(call.body, record.state);
    if (pages.length > 1) {
      throw const CommandError(
        '"%% PageBreak" cannot be used between "%% Repeat-Begin" and '
        '"%% Repeat-End".',
      );
    }
    for (final input in title.names) {
      if (record.state.declaredType(input) == null) {
        throw CommandError('No input is named "$input".');
      }
    }
    record.state.watch(title.names);
    final text = title.render(record.state).trim();
    titles.add(text.isEmpty ? name : text);
    if (record == value.shown) shown = pages.isEmpty ? const [] : pages.single;
  }

  final current = value.records.indexOf(value.shown);
  final shownRecord = value.shown;
  ctx.page.add(
    Builder(
      builder: (context) => RepeatBox(
        titles: titles,
        current: current,
        colour: colour,
        addLabel: call['add']!,
        body: KeyedSubtree(
          key: ValueKey<String>('$name#${shownRecord.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: shown,
          ),
        ),
        onShow: (index) {
          state.replace(name, value!.showing(index));
          ctx.rebuild();
        },
        onAdd: () {
          final records = value!.records;

          // A blank record at the end is shown rather than another added.

          if (!records.last.isFilledIn) {
            state.replace(name, value.showing(records.length - 1));
            ctx.rebuild();
            return;
          }
          ctx.update(
            name,
            RepeatValue([
              ...records,
              state.newRecord(name),
            ], current: records.length),
          );
        },
        onRemove: (index) async {
          final records = value!.records;
          if (records[index].isFilledIn) {
            final sure = await askToConfirm(
              context,
              Confirmation(
                message:
                    'Delete "${titles[index]}" (${index + 1} of '
                    '${records.length})? Its answers will be lost.',
                title: 'Delete this record?',
                yes: 'Delete',
                no: 'Keep it',
                destructive: true,
              ),
            );
            if (!sure) return;
          }
          final kept = [...records]..removeAt(index);
          ctx.update(
            name,
            kept.isEmpty
                ? null
                : RepeatValue(kept, current: index.clamp(0, kept.length - 1)),
          );
        },
      ),
    ),
  );
}

/// A table of the records of a repeat, one row for each record filled in,
/// with a column for each `- field | heading=... | missing=... | width=...`
/// line of the body. Tapping a row shows that record.

void _renderRepeatTable(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  ctx.requireInputs([name]);
  final type = ctx.state.declaredType(name);
  if (type != InputType.repeat) {
    throw CommandError(
      '"$name" must name a %% Repeat, not %% ${type!.command}.',
    );
  }
  final columns = [
    for (final item in parseList(call.body))
      if (parseItemFields(item) case (:final text, :final fields))
        (
          field: text,
          heading: fields['heading'] ?? text,
          missing: fields['missing'] ?? '',
          flex: int.tryParse(fields['width'] ?? '') ?? 1,
        ),
  ];
  if (columns.isEmpty) {
    throw const CommandError(
      'A repeat table needs a column for each "- field | heading=Heading" '
      'line between "%% RepeatTable-Begin" and "%% RepeatTable-End".',
    );
  }

  final state = ctx.state;
  state.watch([name]);
  final value = state.valueOf<RepeatValue>(name);
  final rows = <({int index, List<String> cells})>[];
  for (final (index, record) in (value?.records ?? const []).indexed) {
    if (!record.isFilledIn) continue;
    rows.add((
      index: index,
      cells: [
        for (final column in columns)
          switch (valueText(record.state.activeValue(column.field)).trim()) {
            '' => column.missing,
            final text => text,
          },
      ],
    ));
  }

  ctx.page.add(
    RecordsTable(
      columns: [
        for (final column in columns)
          RecordsColumn(column.heading, column.flex),
      ],
      rows: [for (final row in rows) row.cells],
      empty: call['empty']!,
      onTap: (position) {
        final current = state.valueOf<RepeatValue>(name);
        if (current == null) return;
        state.replace(name, current.showing(rows[position].index));
        ctx.rebuild();
      },
    ),
  );
}

/// Lists, and tables of counts drawn from them.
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
import 'package:markdown_widget_builder/src/model/counts_value.dart';
import 'package:markdown_widget_builder/src/model/input_type.dart';
import 'package:markdown_widget_builder/src/model/named_list.dart';
import 'package:markdown_widget_builder/src/model/survey_state.dart';
import 'package:markdown_widget_builder/src/parser/list_parsing.dart';
import 'package:markdown_widget_builder/src/widgets/counts_table.dart';
import 'package:markdown_widget_builder/src/widgets/required_field.dart';

/// `%% List` and `%% Counts`.

final List<CommandDefinition> tableCommands = [
  const CommandDefinition.block(
    'List',
    params: [ParamSpec('name', required: true), ParamSpec('parent')],
    prepare: _prepareList,
    render: _renderList,
  ),
  const CommandDefinition(
    'Counts',
    params: [
      ParamSpec('name', required: true),
      ParamSpec('rows', required: true),
      ParamSpec('columns', required: true),
      ParamSpec('add'),
      ParamSpec('label', fallback: 'Item'),
      ParamSpec('unit', fallback: 'rows'),
      ParamSpec('warn'),
      ParamSpec('warn_label', fallback: '⚠ High counts:'),
      ParamSpec('arrows'),
      ParamSpec('search', fallback: 'Add a row from the list'),
      ParamSpec('other'),
      ParamSpec('added', fallback: 'Added rows'),
    ],
    input: InputType.counts,
    render: _renderCounts,
  ),
];

/// The list in [call], read from its body: one item per `- ` line, grouped
/// under the values of its parent if it has one.

NamedList _readList(Invocation call) {
  final name = call.identifier('name');
  final parent = call['parent'] == null ? null : call.identifier('parent');
  final items = [
    for (final (:group, :item)
        in parent == null
            ? [
                for (final item in parseList(call.body))
                  (group: null, item: item),
              ]
            : parseGroupedList(call.body))
      if (parseItemFields(item) case (:final text, :final fields))
        ListItem(text, fields: fields, group: group),
  ];
  return NamedList(name, items, parent: parent);
}

/// Lists are known before anything is rendered, so that a table may use a
/// list written below it.

void _prepareList(SurveyState state, Invocation call) =>
    state.defineList(_readList(call));

/// A list shows nothing: it only checks what it is given.

void _renderList(CommandContext ctx, Invocation call) {
  final list = _readList(call);
  if (list.items.isEmpty) {
    throw CommandError(
      'The list "${list.name}" has no items. Give one per line as "- item"'
      '${list.parent == null ? '' : ', under a line naming a value of "${list.parent}"'}.',
    );
  }
  if (list.parent case final String parent) {
    if (parent == list.name) {
      throw const CommandError('A list cannot be its own parent.');
    }
    ctx.requireInputs([parent]);
  }
}

/// The list named in parameter [key], which must exist.

NamedList _list(CommandContext ctx, Invocation call, String key) {
  final name = call.identifier(key);
  final list = ctx.state.listNamed(name);
  if (list != null) return list;
  final known = ctx.state.listNames;
  throw CommandError(
    'No list is named "$name". '
    '${known.isEmpty ? 'Write one as %% List-Begin($name) ... %% List-End.' : 'Lists: ${known.join(', ')}.'}',
  );
}

/// A table with a row for each item of the `rows` list and a column for each
/// item of the `columns` list, in which a count is entered for each cell.

void _renderCounts(CommandContext ctx, Invocation call) {
  final name = call.identifier('name');
  final rowsList = _list(ctx, call, 'rows');
  final columnsList = _list(ctx, call, 'columns');
  final addList = call['add'] == null ? null : _list(ctx, call, 'add');
  final arrows = call.condition('arrows');
  final warnText = call['warn'];
  final warn = warnText == null ? null : int.tryParse(warnText.trim());
  if (warnText != null && (warn == null || warn < 0)) {
    throw CommandError('"warn" must be a whole number, not "$warnText".');
  }
  final parents = {
    for (final list in [rowsList, columnsList, ?addList]) ?list.parent,
  };
  ctx.requireInputs({...parents, ...?arrows?.names});

  final state = ctx.state;
  final label = call['label']!;
  final info = ctx.registerInput(
    name,
    InputType.counts,
    initial: CountsValue.empty,
    label: label,
  );

  List<String> rowsIn(ConditionScope scope) => [
    for (final item in rowsList.itemsIn(scope)) item.text,
  ];
  List<ListItem> columnsIn(ConditionScope scope) => columnsList.itemsIn(scope);

  // The rows and columns belong to the answers of their lists' parents, so
  // the counts go when those change.

  info
    ..resetOn = parents
    ..resetTo = CountsValue.empty
    ..toResponse = (value, scope) {
      if (value is! CountsValue || value.isEmpty) return null;
      final rows = rowsIn(scope);
      final columns = columnsIn(scope);
      // A row is unlisted when it is on neither list for these answers,
      // so was typed in by hand.
      final listed = {
        ...rows,
        ...?addList?.itemsIn(scope).map((item) => item.text),
      };
      return {
        'columns': [
          for (final column in columns)
            {'label': column.text, ...column.fields},
        ],
        'added': value.added,
        'unlisted': [
          for (final row in value.added)
            if (!listed.contains(row)) row,
        ],
        'counts': [
          for (final row in [...rows, ...value.added])
            for (final column in columns)
              if (value.countOf(row, column.text) > 0)
                {
                  'row': row,
                  'column': column.text,
                  'count': value.countOf(row, column.text),
                },
        ],
      };
    }
    ..problem = (value) {
      if (value is! CountsValue) return null;
      final empty = [
        for (final row in value.added)
          if (!value.rowHasCounts(row)) row,
      ];
      if (empty.isEmpty) return null;
      return 'Enter a count for ${empty.join(', ')}, or remove '
          '${empty.length == 1 ? 'it' : 'them'}.';
    }
    ..format = (value, format, scope) {
      final counts = value is CountsValue ? value : CountsValue.empty;
      final counted = {
        for (final row in [...rowsIn(scope), ...counts.added])
          if (counts.rowHasCounts(row)) row,
      }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return switch (format) {
        'rows' => '${counted.length}',
        'total' => '${counts.total}',
        'table' => _countsTable(
          label,
          [for (final column in columnsIn(scope)) column.text],
          counted,
          counts,
        ),
        _ => null,
      };
    };

  // Counts kept by the position of their column are placed now that the
  // columns are known.

  final rows = rowsIn(state);
  final columns = columnsIn(state);
  var value = state.valueOf<CountsValue>(name) ?? CountsValue.empty;
  if (value.byPosition.isNotEmpty && columns.isNotEmpty) {
    value = value.placed(rows, [for (final column in columns) column.text]);
    state.replace(name, value);
  }

  ctx.page.add(
    RequiredField.of(
      state,
      name,
      child: CountsTable(
        rows: rows,
        columns: [for (final column in columns) column.text],
        pool: [...?addList?.itemsIn(state).map((item) => item.text)],
        value: value,
        label: label,
        unit: call['unit']!,
        warn: warn,
        warnLabel: call['warn_label']!,
        arrows: arrows?.holds(state) ?? true,
        searchLabel: addList == null ? null : call['search'],
        otherLabel: call['other'],
        addedLabel: call['added']!,
        onChanged: (value) => ctx.update(name, value, always: false),
      ),
    ),
  );
}

/// The [rows] of [counts] as a markdown table, under a header of [label]
/// and the [columns], with each count in bold and a dash where there is
/// none. Nothing when there are no rows, so that a fallback may stand in.

String _countsTable(
  String label,
  List<String> columns,
  List<String> rows,
  CountsValue counts,
) {
  if (rows.isEmpty) return '';
  String cell(String text) => text.replaceAll('|', r'\|');
  final lines = [
    '| ${cell(label)} | ${columns.map(cell).join(' | ')} |',
    '| :-- |${' :-: |' * columns.length}',
    for (final row in rows)
      '| ${cell(row)} | ${[for (final column in columns)
        if (counts.countOf(row, column) case final count when count > 0) '**$count**' else '–'].join(' | ')} |',
  ];
  return '\n${lines.join('\n')}\n';
}

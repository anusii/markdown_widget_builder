/// A table in which a count is entered for each row and column.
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

import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/logic/confirmation.dart';
import 'package:markdown_widget_builder/src/model/counts_value.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';
import 'package:markdown_widget_builder/src/widgets/counts_add_rows.dart';
import 'package:markdown_widget_builder/src/widgets/counts_row.dart';

/// The table of a `%% Counts` command: a summary, a heading, a row for each
/// of [rows] and of the rows added, and the means to add rows from [pool]
/// or typed in.

class CountsTable extends StatefulWidget {
  /// The rows the table always has.

  final List<String> rows;

  /// The column headings.

  final List<String> columns;

  /// Rows that may be added, searched as one types. Empty for none.

  final List<String> pool;

  final CountsValue value;

  /// The heading of the first column.

  final String label;

  /// What a row is called in the summary, e.g. "spp".

  final String unit;

  /// Counts above this are marked and listed in the summary.

  final int? warn;
  final String warnLabel;

  /// Whether each cell has arrows to step its count up and down.

  final bool arrows;

  /// The heading of the search for rows in [pool], or null for none.

  final String? searchLabel;

  /// The heading of the box for typing a row in, or null for none.

  final String? otherLabel;

  /// The heading above the rows added.

  final String addedLabel;

  final ValueChanged<CountsValue> onChanged;

  const CountsTable({
    super.key,
    required this.rows,
    required this.columns,
    required this.pool,
    required this.value,
    required this.label,
    required this.unit,
    required this.warnLabel,
    required this.arrows,
    required this.addedLabel,
    required this.onChanged,
    this.warn,
    this.searchLabel,
    this.otherLabel,
  });

  @override
  State<CountsTable> createState() => _CountsTableState();
}

class _CountsTableState extends State<CountsTable> {
  // The value as last changed here. The survey is not rebuilt for every
  // count, so the table keeps its own copy, and takes the survey's when the
  // survey changes it.

  late CountsValue _value = widget.value;

  /// Show only the rows with a count, for a quick check.

  bool _dataOnly = false;

  @override
  void didUpdateWidget(CountsTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.value, oldWidget.value)) _value = widget.value;
  }

  List<String> get _allRows => [
    ...widget.rows,
    for (final row in _value.added)
      if (!widget.rows.contains(row)) row,
  ];

  void _change(CountsValue value) {
    setState(() => _value = value);
    widget.onChanged(value);
  }

  void _setCount(String row, String column, int count) =>
      _change(_value.withCount(row, column, count));

  void _add(String row) {
    final name = row.trim();
    if (name.isEmpty) return;
    if (_allRows.contains(name)) {
      showSnack(context, '$name is already in the table.');
      return;
    }
    _change(_value.withAdded(name));
    showSnack(context, 'Added: $name');
  }

  Future<void> _remove(String row) async {
    final remove = await askToConfirm(
      context,
      Confirmation(
        title: 'Remove $row?',
        message:
            '$row and any counts entered for it will be taken out of '
            'the table.',
        yes: 'Remove',
        destructive: true,
      ),
    );
    if (remove && mounted) _change(_value.without(row));
  }

  @override
  Widget build(BuildContext context) {
    final rows = _dataOnly
        ? _allRows.where(_value.rowHasCounts).toList()
        : _allRows;
    final firstAdded = rows.indexWhere((row) => !widget.rows.contains(row));
    final empty = widget.columns.isEmpty;

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(context),
              if (empty)
                _note(context, 'Nothing to count yet.')
              else ...[
                _Header(label: widget.label, columns: widget.columns),
                for (final (index, row) in rows.indexed) ...[
                  if (index == firstAdded) _Divider(widget.addedLabel),
                  CountsRow(
                    key: ValueKey<String>(row),
                    name: row,
                    index: index,
                    added: !widget.rows.contains(row),
                    columns: widget.columns,
                    value: _value,
                    warn: widget.warn,
                    arrows: widget.arrows,
                    onCount: (column, count) => _setCount(row, column, count),
                    onRemove: () => _remove(row),
                  ),
                ],
                if (_dataOnly && rows.isEmpty)
                  _note(context, 'No counts entered yet.'),
                if (widget.searchLabel != null || widget.otherLabel != null)
                  CountsAddRows(
                    pool: widget.pool,
                    inTable: _allRows.toSet(),
                    searchLabel: widget.searchLabel,
                    otherLabel: widget.otherLabel,
                    onAdd: _add,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(BuildContext context, String text) => Container(
    padding: const EdgeInsets.all(24),
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: Text(text, textAlign: TextAlign.center),
  );

  Widget _summary(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final warn = widget.warn;
    final high = [
      if (warn != null)
        for (final row in _allRows)
          for (final column in widget.columns)
            if (_value.countOf(row, column) > warn)
              '$row (${_value.countOf(row, column)})',
    ];
    final counted = _allRows.where(_value.rowHasCounts).length;
    return Container(
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          _Pill('$counted ${widget.unit}'),
          _Pill('${_value.total} total'),
          if (high.isNotEmpty)
            _Pill('${widget.warnLabel} ${high.join(', ')}', warning: true),
          FilterChip(
            label: Text(_dataOnly ? 'Show all' : 'Data only'),
            selected: _dataOnly,
            onSelected: (value) => setState(() => _dataOnly = value),
            tooltip: 'Show only the rows with a count',
          ),
        ],
      ),
    );
  }
}

/// A figure in the summary above the table.

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warning ? Colors.amber.shade100 : scheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: warning ? Colors.brown.shade800 : scheme.onSurface,
        ),
      ),
    );
  }
}

/// The heading: the name of the first column and the column headings.

class _Header extends StatelessWidget {
  const _Header({required this.label, required this.columns});

  final String label;
  final List<String> columns;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: scheme.onSecondaryContainer,
      fontWeight: FontWeight.w600,
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        border: Border(bottom: BorderSide(color: scheme.outline)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: countsNameFlex,
            child: Text(label, style: style),
          ),
          for (final column in columns)
            Expanded(
              flex: countsColumnFlex,

              // A long heading takes two lines, and shrinks rather than
              // break a word on a narrow screen.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _twoLines(column),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: style?.copyWith(fontSize: 12, height: 1.1),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// [heading] on two lines when it has three words or more, as "Outside
  /// Veg Type" does.

  static String _twoLines(String heading) {
    final words = heading.split(' ');
    if (words.length < 3) return heading;
    return '${words.first}\n${words.skip(1).join(' ')}';
  }
}

/// The heading above the rows added.

class _Divider extends StatelessWidget {
  const _Divider(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHigh,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: Text(label, style: Theme.of(context).textTheme.labelLarge),
  );
}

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

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:markdown_widget_builder/src/logic/confirmation.dart';
import 'package:markdown_widget_builder/src/model/counts_value.dart';
import 'package:markdown_widget_builder/src/widgets/confirm_dialog.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

// The share of a row taken by the row's name, and by each column.

const int _nameFlex = 9;
const int _columnFlex = 4;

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
                  _Row(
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
                  _AddRows(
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
            flex: _nameFlex,
            child: Text(label, style: style),
          ),
          for (final column in columns)
            Expanded(
              flex: _columnFlex,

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

/// One row of the table and its count in each column.

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.name,
    required this.index,
    required this.added,
    required this.columns,
    required this.value,
    required this.warn,
    required this.arrows,
    required this.onCount,
    required this.onRemove,
  });

  final String name;
  final int index;
  final bool added;
  final List<String> columns;
  final CountsValue value;
  final int? warn;
  final bool arrows;
  final void Function(String column, int count) onCount;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasCounts = value.rowHasCounts(name);
    final background = hasCounts
        ? scheme.primaryContainer.withValues(alpha: 0.45)
        : index.isOdd
        ? scheme.surfaceContainerLow
        : scheme.surface;

    return Container(
      decoration: BoxDecoration(
        color: background,
        border: Border(
          bottom: BorderSide(color: scheme.outlineVariant, width: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Row(
        children: [
          Expanded(
            flex: _nameFlex,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    added ? '$name ✱' : name,
                    style: TextStyle(
                      fontWeight: hasCounts
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
                if (added)
                  IconButton(
                    tooltip: 'Remove $name',
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    color: scheme.error,
                    icon: const Icon(Icons.close),
                    onPressed: onRemove,
                  ),
              ],
            ),
          ),
          for (final column in columns)
            Expanded(
              flex: _columnFlex,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _CountCell(
                  key: ValueKey<String>(column),
                  count: value.countOf(name, column),
                  warn: warn,
                  arrows: arrows,
                  onChanged: (count) => onCount(column, count),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The count in one cell: typed in, or stepped with the arrows beside it.

class _CountCell extends StatefulWidget {
  const _CountCell({
    super.key,
    required this.count,
    required this.warn,
    required this.arrows,
    required this.onChanged,
  });

  final int count;
  final int? warn;
  final bool arrows;
  final ValueChanged<int> onChanged;

  @override
  State<_CountCell> createState() => _CountCellState();
}

class _CountCellState extends State<_CountCell> {
  late final TextEditingController _controller = TextEditingController(
    text: _text(widget.count),
  );

  static String _text(int count) => count == 0 ? '' : '$count';

  @override
  void didUpdateWidget(_CountCell oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Keep the text in step when the count changes other than by typing:
    // the arrows, or the table cleared.

    if ((int.tryParse(_controller.text) ?? 0) != widget.count) {
      _controller.text = _text(widget.count);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _step(int by) {
    final next = (widget.count + by).clamp(0, 9999);
    _controller.text = _text(next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = widget.count;
    final high = widget.warn != null && count > widget.warn!;
    final fill = high
        ? Colors.amber.withValues(alpha: 0.45)
        : count > 0
        ? scheme.primary.withValues(alpha: 0.18)
        : scheme.surfaceContainerLowest;

    final field = TextField(
      controller: _controller,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      style: TextStyle(
        fontWeight: count > 0 ? FontWeight.bold : FontWeight.normal,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        border: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: high ? Colors.amber.shade800 : scheme.outlineVariant,
          ),
        ),
      ),
      onChanged: (text) => widget.onChanged(int.tryParse(text) ?? 0),
    );

    if (!widget.arrows) return field;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 64) return field;
        return Row(
          children: [
            Expanded(child: field),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StepButton(icon: Icons.arrow_drop_up, onTap: () => _step(1)),
                _StepButton(
                  icon: Icons.arrow_drop_down,
                  onTap: count == 0 ? null : () => _step(-1),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: SizedBox(
      width: 22,
      height: 19,
      child: Icon(
        icon,
        size: 22,
        color: onTap == null ? Theme.of(context).disabledColor : null,
      ),
    ),
  );
}

/// Add rows to the table: from the pool, searched as one types, or any name
/// typed in.

class _AddRows extends StatefulWidget {
  const _AddRows({
    required this.pool,
    required this.inTable,
    required this.searchLabel,
    required this.otherLabel,
    required this.onAdd,
  });

  final List<String> pool;
  final Set<String> inTable;
  final String? searchLabel;
  final String? otherLabel;
  final ValueChanged<String> onAdd;

  @override
  State<_AddRows> createState() => _AddRowsState();
}

class _AddRowsState extends State<_AddRows> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _typed = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _typed.dispose();
    super.dispose();
  }

  void _addTyped() {
    widget.onAdd(_typed.text.replaceAll(RegExp(r'[\t\r\n\v\f]+'), ' '));
    _typed.clear();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelLarge;
    final pool = widget.pool;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.searchLabel case final String label) ...[
            Text(label, style: labelStyle),
            const SizedBox(height: 8),
            RawAutocomplete<String>(
              textEditingController: _search,
              focusNode: _searchFocus,
              optionsBuilder: (value) {
                final text = value.text.trim().toLowerCase();
                return text.isEmpty
                    ? pool
                    : pool.where((row) => row.toLowerCase().contains(text));
              },
              onSelected: (row) {
                widget.onAdd(row);
                _search.clear();
                _searchFocus.unfocus();
              },
              fieldViewBuilder: (context, controller, focus, submit) =>
                  TextField(
                    controller: controller,
                    focusNode: focus,
                    decoration: InputDecoration(
                      hintText: pool.isEmpty
                          ? 'Nothing to add yet'
                          : 'Type to search…',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
              optionsViewBuilder: (context, onSelected, options) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: 280,
                      maxWidth: 520,
                    ),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final row = options.elementAt(index);
                        final inTable = widget.inTable.contains(row);
                        return ListTile(
                          dense: true,
                          enabled: !inTable,
                          title: Text(row),
                          trailing: Text(
                            inTable ? 'In table' : '+ Add',
                            style: TextStyle(
                              color: inTable ? null : scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: inTable ? null : () => onSelected(row),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (widget.searchLabel != null && widget.otherLabel != null)
            const SizedBox(height: 12),
          if (widget.otherLabel case final String label) ...[
            Text(label, style: labelStyle),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _typed,
                    decoration: const InputDecoration(
                      hintText: 'Type a new name…',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addTyped(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _addTyped,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The records of a repeat, one at a time, and a table of them.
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

import 'package:markdown_widget_builder/src/utils/colour.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';
import 'package:markdown_widget_builder/src/widgets/group_box.dart';

/// The records of a `%% Repeat`, shown one at a time as Survey123 shows
/// them: a bar with the title and number of the record shown and buttons
/// to go to the record before or after or delete the one shown, the
/// questions of the record shown, and a button to add a record.

class RepeatBox extends StatelessWidget {
  /// The title of each record.

  final List<String> titles;

  /// The position of the record shown.

  final int current;

  /// The questions of the record shown.

  final Widget body;

  final Color? colour;

  /// Text on the button that adds a record.

  final String addLabel;

  final ValueChanged<int> onShow;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  const RepeatBox({
    super.key,
    required this.titles,
    required this.current,
    required this.body,
    required this.addLabel,
    required this.onShow,
    required this.onAdd,
    required this.onRemove,
    this.colour,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background = colour == null
        ? scheme.surfaceContainerLow
        : backgroundFor(context, colour!);
    final edge = shadeOf(context, background);
    final count = titles.length;

    final bar = Material(
      color: edge,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                titles[current],
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Previous record',
              onPressed: current > 0 ? () => onShow(current - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${current + 1} of $count'),
            IconButton(
              tooltip: 'Next record',
              onPressed: current < count - 1 ? () => onShow(current + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: 'Delete this record',
              onPressed: () => onRemove(current),
              icon: Icon(Icons.delete_outline, color: scheme.error),
            ),
          ],
        ),
      ),
    );

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: edge),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              bar,
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: InsideBox(children: [body]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add),
                    label: Text(addLabel),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One column of a [RecordsTable].

class RecordsColumn {
  final String heading;

  /// The share of the width the column takes, against the others.

  final int flex;

  const RecordsColumn(this.heading, this.flex);
}

/// The records of a repeat as a table, one row for each, as the summaries
/// of Survey123 forms show them. Tapping a row shows that record.

class RecordsTable extends StatelessWidget {
  final List<RecordsColumn> columns;
  final List<List<String>> rows;

  /// Shown instead of rows when there are none.

  final String empty;

  /// Called with the position of the record whose row is tapped.

  final ValueChanged<int>? onTap;

  const RecordsTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.empty,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final bold = small?.copyWith(fontWeight: FontWeight.bold);
    final line = theme.colorScheme.outlineVariant;

    Widget row(List<String> cells, TextStyle? style, [VoidCallback? tap]) {
      final content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < columns.length; i++)
              Expanded(
                flex: columns[i].flex,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(i < cells.length ? cells[i] : '', style: style),
                ),
              ),
          ],
        ),
      );
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: line)),
        ),
        child: tap == null ? content : InkWell(onTap: tap, child: content),
      );
    }

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              row([for (final column in columns) column.heading], bold),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(empty, style: small),
                ),
              for (var i = 0; i < rows.length; i++)
                row(rows[i], small, onTap == null ? null : () => onTap!(i)),
            ],
          ),
        ),
      ),
    );
  }
}

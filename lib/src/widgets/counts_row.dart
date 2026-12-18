/// A row of a counts table and the count in each of its cells.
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

import 'package:markdown_widget_builder/src/model/counts_value.dart';

// The share of a row taken by the row's name, and by each column.

const int countsNameFlex = 9;
const int countsColumnFlex = 4;

/// One row of the table and its count in each column.

class CountsRow extends StatelessWidget {
  const CountsRow({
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
            flex: countsNameFlex,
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
              flex: countsColumnFlex,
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

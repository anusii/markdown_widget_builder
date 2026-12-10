/// Widgets placed side by side in a row.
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

import 'package:markdown_widget_builder/src/model/cell_width.dart';
import 'package:markdown_widget_builder/src/widgets/content_width.dart';

/// One item of a row: [child] at [width], or blank space when [child] is
/// null.

class RowItem {
  final CellWidth width;
  final Widget? child;

  /// Whether the item takes part in the row, asked each time the row is
  /// laid out. A closed section takes no room. Null means always.

  final bool Function()? isShown;

  const RowItem(this.width, [this.child, this.isShown]);

  bool get shown => isShown?.call() ?? true;
}

/// The widgets of a `%% Cell` block at the width it gives them. Its row
/// reads [width] and lays out [child]; on its own it is just [child].

class RowCell extends StatelessWidget {
  final CellWidth width;
  final Widget child;

  const RowCell({super.key, required this.width, required this.child});

  @override
  Widget build(BuildContext context) => child;
}

/// Blank space made by `%% Spacer` in a row. Its row reads [width]; on its
/// own it takes no space.

class RowSpacer extends StatelessWidget {
  final CellWidth width;

  const RowSpacer({super.key, required this.width});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// [items] side by side, [gap] pixels apart.
///
/// The row is as wide as other content on the page (or fills its cell when
/// rows are nested), and shares that width among the items shown as
/// described by [resolveWidths].

class RowLayout extends StatelessWidget {
  final List<RowItem> items;
  final double gap;
  final CrossAxisAlignment align;

  const RowLayout({
    super.key,
    required this.items,
    this.gap = 16,
    this.align = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final item in items)
        if (item.shown) item,
    ];
    if (shown.isEmpty) return const SizedBox.shrink();

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final total = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : contentWidthOf(context);
            final widths = resolveWidths([
              for (final item in shown) item.width,
            ], total - gap * (shown.length - 1));
            return Row(
              crossAxisAlignment: align,
              children: [
                for (int i = 0; i < shown.length; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  SizedBox(
                    width: widths[i],
                    child: _cell(shown[i].child, widths[i]),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget? _cell(Widget? child, double width) =>
      child == null ? null : RowCellScope(width: width, child: child);
}

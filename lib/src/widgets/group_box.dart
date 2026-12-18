/// A titled box holding a group of questions.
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

/// [children] in a box with a [title] bar, on a background of [colour] if
/// given. Tapping the title folds the box away and opens it again; it
/// starts folded when [collapsed]. A box with a blank title has no bar and
/// is always open.

class GroupBox extends StatefulWidget {
  final String title;
  final Color? colour;
  final bool collapsed;
  final List<Widget> children;

  const GroupBox({
    super.key,
    required this.title,
    required this.children,
    this.colour,
    this.collapsed = false,
  });

  @override
  State<GroupBox> createState() => _GroupBoxState();
}

class _GroupBoxState extends State<GroupBox> {
  late bool _open = !widget.collapsed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background = widget.colour == null
        ? scheme.surfaceContainerLow
        : backgroundFor(context, widget.colour!);
    final edge = shadeOf(context, background);
    final hasTitle = widget.title.trim().isNotEmpty;

    final box = Container(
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
          if (hasTitle)
            Material(
              color: edge,
              child: InkWell(
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(_open ? Icons.expand_less : Icons.expand_more),
                    ],
                  ),
                ),
              ),
            ),
          if (_open || !hasTitle)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: InsideBox(children: widget.children),
            ),
        ],
      ),
    );

    return Center(
      child: FractionallySizedBox(
        widthFactor: contentFactorOf(context),
        child: box,
      ),
    );
  }
}

/// [children] one above the other, filling the box they are in, as the
/// widgets of a row cell fill the cell.

class InsideBox extends StatelessWidget {
  final List<Widget> children;

  const InsideBox({super.key, required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => RowCellScope(
      width: constraints.maxWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

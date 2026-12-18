/// How wide a widget's content is, in the page or in a row cell.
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

import 'package:markdown_widget_builder/src/constants/pkg.dart'
    show contentWidthFactor, screenWidth;

/// Marks [child] as the content of a row cell [width] pixels wide.
///
/// On a page, widgets take [contentWidthFactor] of the width and are
/// centred. Inside a cell they fill the cell instead, so that the row, not
/// each widget, decides how wide they are.

class RowCellScope extends InheritedWidget {
  final double width;

  const RowCellScope({super.key, required this.width, required super.child});

  static RowCellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RowCellScope>();

  @override
  bool updateShouldNotify(RowCellScope oldWidget) => width != oldWidget.width;
}

/// The fraction of the width that content takes on a page, set by the app
/// through `MarkdownWidgetBuilder.contentWidthFactor`. Without one, content
/// takes [contentWidthFactor].

class ContentWidthScope extends InheritedWidget {
  final double factor;

  const ContentWidthScope({
    super.key,
    required this.factor,
    required super.child,
  });

  /// The fraction of the width that content takes on a page.

  static double factorOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ContentWidthScope>()?.factor ??
      contentWidthFactor;

  @override
  bool updateShouldNotify(ContentWidthScope oldWidget) =>
      factor != oldWidget.factor;
}

/// The fraction of the available width that a widget's content takes: all
/// of it in a row cell, otherwise that of its [ContentWidthScope].

double contentFactorOf(BuildContext context) =>
    RowCellScope.maybeOf(context) == null
    ? ContentWidthScope.factorOf(context)
    : 1.0;

/// The width in pixels of a widget's content: the width of its row cell,
/// otherwise its [ContentWidthScope] fraction of the screen width.

double contentWidthOf(BuildContext context) =>
    RowCellScope.maybeOf(context)?.width ??
    screenWidth(context) * ContentWidthScope.factorOf(context);

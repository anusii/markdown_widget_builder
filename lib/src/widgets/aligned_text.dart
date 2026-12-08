/// Plain text with alignment and optional heading size.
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

import 'package:markdown_widget_builder/src/constants/pkg.dart'
    show contentWidthFactor, screenWidth;
import 'package:markdown_widget_builder/src/utils/justify_text.dart';

/// Plain text aligned left, right, centre or justified, optionally styled as
/// a heading of level 1 to 6.

class AlignedText extends StatelessWidget {
  final String content;

  /// `Left`, `Right`, `Center` or `Justify`.

  final String align;

  /// The heading level, or null for body text.

  final int? headingLevel;

  const AlignedText({
    super.key,
    required this.content,
    required this.align,
    this.headingLevel,
  });

  static const Map<int, double> _headingSizes = {
    1: 64,
    2: 48,
    3: 36,
    4: 24,
    5: 16,
    6: 12,
  };

  static const Map<String, TextAlign> _alignments = {
    'Left': TextAlign.left,
    'Right': TextAlign.right,
    'Center': TextAlign.center,
  };

  @override
  Widget build(BuildContext context) {
    final width = screenWidth(context) * contentWidthFactor;
    final level = headingLevel;
    final style = DefaultTextStyle.of(context).style.merge(
      level == null
          ? const TextStyle(fontSize: 16)
          : TextStyle(
              fontSize: _headingSizes[level],
              fontWeight: FontWeight.bold,
            ),
    );

    return Center(
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: align == 'Justify'
            ? RichText(
                text: TextSpan(children: justifyText(content, style, width)),
              )
            : Text(
                content,
                textAlign: _alignments[align] ?? TextAlign.left,
                style: style,
              ),
      ),
    );
  }
}

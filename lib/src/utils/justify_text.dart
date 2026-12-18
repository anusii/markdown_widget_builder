/// Justifies text by spreading the spaces between words.
///
/// Copyright (C) 2024, Software Innovation Institute, ANU.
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

final RegExp _space = RegExp(r'\s');
final RegExp _spaces = RegExp(r'\s+');

/// [text] as spans, one per line, with the room left on each line within
/// [maxWidth] shared equally between the gaps between its words. A line that
/// fills the width, or has a single word, is left as it is.

List<TextSpan> justifyText(String text, TextStyle style, double maxWidth) {
  List<String> lines = text.split('\n');
  List<TextSpan> justifiedSpans = [];

  for (String line in lines) {
    String trimmedLine = line.trim();
    bool hasWhitespace = trimmedLine.contains(_space);

    List<String> units;

    if (hasWhitespace) {
      units = trimmedLine.split(_spaces);
    } else {
      // A line without spaces, as in Chinese or Japanese, is spread between
      // its characters (grapheme clusters).

      units = trimmedLine.characters.toList();
    }

    if (units.length <= 1) {
      justifiedSpans.add(TextSpan(text: trimmedLine, style: style));
      continue;
    }

    // A line that already fills the width, or wraps, is left as it is.

    if (_widthOf(trimmedLine, style, maxWidth) >= maxWidth) {
      justifiedSpans.add(TextSpan(text: trimmedLine, style: style));
      continue;
    }

    // The spaces are dropped, and each gap becomes a box as wide as its
    // share of the room the words leave.

    final gapCount = units.length - 1;
    final gap =
        (maxWidth - _widthOf(units.join(), style, double.infinity)) / gapCount;

    List<InlineSpan> spanChildren = [];
    for (int i = 0; i < units.length; i++) {
      spanChildren.add(TextSpan(text: units[i], style: style));
      if (i < units.length - 1) {
        spanChildren.add(WidgetSpan(child: SizedBox(width: gap)));
      }
    }

    justifiedSpans.add(TextSpan(children: spanChildren));
  }

  return justifiedSpans;
}

/// The width [text] takes in [style], laid out within [maxWidth].

double _widthOf(String text, TextStyle style, double maxWidth) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(text: text, style: style),
  )..layout(maxWidth: maxWidth);
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Commands for headings and aligned text.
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

import 'package:markdown_widget_builder/src/commands/command.dart';
import 'package:markdown_widget_builder/src/widgets/aligned_text.dart';

const ParamSpec _text = ParamSpec('text', required: true);

/// Headings and aligned text. Each holds one line of plain text, so each is
/// a one-line command with the alignment as a parameter.

final List<CommandDefinition> textCommands = [
  // `H1` (largest) to `H6`.
  for (int level = 1; level <= 6; level++)
    CommandDefinition(
      'H$level',
      params: const [
        _text,
        ParamSpec('align', fallback: 'left'),
      ],
      render: (ctx, call) => ctx.page.add(
        AlignedText(
          content: call.text('text'),
          align: _alignment(call),
          headingLevel: level,
        ),
      ),
    ),
  CommandDefinition(
    'Align',
    params: const [_text, ParamSpec('align', required: true)],
    render: (ctx, call) => ctx.page.add(
      AlignedText(content: call.text('text'), align: _alignment(call)),
    ),
  ),
];

/// The alignment in `align`: `left`, `right`, `center` or `justify`.

TextAlign _alignment(Invocation call) {
  final value = call['align']!;
  return switch (value.trim()) {
    'left' => TextAlign.left,
    'right' => TextAlign.right,
    'center' => TextAlign.center,
    'justify' => TextAlign.justify,
    _ => throw CommandError(
      'Unknown alignment "$value". Use left, right, center or justify.',
    ),
  };
}

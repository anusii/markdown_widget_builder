/// Colours written in the markdown.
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

/// The colour in [text]: `#rgb`, `#rrggbb` or `#aarrggbb`, or null when
/// it is none of these.

Color? parseColour(String text) {
  var hex = text.trim();
  if (!hex.startsWith('#')) return null;
  hex = hex.substring(1);
  if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
  if (hex.length == 6) hex = 'ff$hex';
  if (hex.length != 8) return null;
  final value = int.tryParse(hex, radix: 16);
  return value == null ? null : Color(value);
}

/// [colour] as a background behind text of the theme: as it is in a light
/// theme, and toned down to a tint of the surface in a dark one, where a
/// pale colour would hide light text.

Color backgroundFor(BuildContext context, Color colour) {
  final scheme = Theme.of(context).colorScheme;
  if (scheme.brightness == Brightness.light) return colour;
  return Color.alphaBlend(colour.withValues(alpha: 0.12), scheme.surface);
}

/// A slightly deeper shade of [background], for a header or border on it.

Color shadeOf(BuildContext context, Color background) {
  final scheme = Theme.of(context).colorScheme;
  return Color.alphaBlend(scheme.onSurface.withValues(alpha: 0.08), background);
}

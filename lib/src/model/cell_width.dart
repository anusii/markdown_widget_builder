/// The width of an item in a row and how widths are shared out.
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

/// The width of one item in a row: a percentage of the row, a fixed number
/// of logical pixels, or an equal share of whatever space is left.

sealed class CellWidth {
  const CellWidth();

  /// Reads a width written as `50%`, `200px`, `200` or `auto`. Returns null
  /// for anything else, including a percentage above 100 and a width of 0.

  static CellWidth? tryParse(String text) {
    final value = text.trim().toLowerCase();
    if (value == 'auto') return const AutoWidth();

    if (value.endsWith('%')) {
      final percent = double.tryParse(
        value.substring(0, value.length - 1).trim(),
      );
      if (percent == null || percent <= 0 || percent > 100) return null;
      return PercentWidth(percent);
    }

    final pixels = tryParsePixels(value);
    if (pixels == null || pixels <= 0) return null;
    return PixelWidth(pixels);
  }
}

/// An equal share of the space left once every other width is taken.

class AutoWidth extends CellWidth {
  const AutoWidth();
}

/// A percentage of the row's width, not counting the gaps between items.

class PercentWidth extends CellWidth {
  final double percent;

  const PercentWidth(this.percent);
}

/// A fixed width in logical pixels.

class PixelWidth extends CellWidth {
  final double pixels;

  const PixelWidth(this.pixels);
}

/// Reads a length in logical pixels written as `16` or `16px`. Returns null
/// if [text] is not a finite number of at least 0.

double? tryParsePixels(String text) {
  var value = text.trim().toLowerCase();
  if (value.endsWith('px')) {
    value = value.substring(0, value.length - 2).trim();
  }
  final pixels = double.tryParse(value);
  if (pixels == null || !pixels.isFinite || pixels < 0) return null;
  return pixels;
}

/// The width in logical pixels of each item with [widths] in a row whose
/// items have [available] pixels between them, i.e. the row's width less
/// its gaps.
///
/// Pixel and percentage widths are taken first, and `auto` items share
/// what is left equally. If the pixel and percentage widths alone are
/// wider than the row, they are scaled down in proportion so that the row
/// still fits, and `auto` items get no space.

List<double> resolveWidths(List<CellWidth> widths, double available) {
  final space = available > 0 ? available : 0.0;

  double sized(CellWidth width) => switch (width) {
    AutoWidth() => 0,
    PercentWidth(:final percent) => space * percent / 100,
    PixelWidth(:final pixels) => pixels,
  };

  final taken = widths.fold<double>(0, (sum, w) => sum + sized(w));
  final autoCount = widths.whereType<AutoWidth>().length;

  if (taken > space) {
    final scale = space / taken;
    return [for (final w in widths) sized(w) * scale];
  }

  final share = autoCount == 0 ? 0.0 : (space - taken) / autoCount;
  return [for (final w in widths) w is AutoWidth ? share : sized(w)];
}

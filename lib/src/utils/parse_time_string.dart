/// Time parser for countdown timer widgets.
///
// Time-stamp: <Thursday 2024-11-14 21:33:15 +1100 Graham Williams>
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

final RegExp _units = RegExp(
  r'^(?:(\d+)\s*h)?\s*(?:(\d+)\s*m)?\s*(?:(\d+)\s*s)?$',
);

/// Parses a duration and returns the total number of seconds, or null if the
/// text is not a valid, non-zero duration.
///
/// Accepted forms: "1h30m45s", "1h 30m 45s", "45m", "30s", or a plain number
/// of seconds such as "90". Units are lower-case.

int? parseTimeString(String timeString) {
  final text = timeString.trim();
  if (text.isEmpty) return null;

  final plain = int.tryParse(text);
  if (plain != null) return plain > 0 ? plain : null;

  final match = _units.firstMatch(text);
  if (match == null) return null;

  int part(int group) => int.parse(match.group(group) ?? '0');
  final total = part(1) * 3600 + part(2) * 60 + part(3);
  return total > 0 ? total : null;
}
